# frozen_string_literal: true

require "digest"
require "uri"

module ::DiscourseNextcloudOffice
  # Recognizes Nextcloud Office share links on the configured origin; it does
  # not prove who created the share or that it grants download access.
  module OfficeUrl
    TOKEN_PATTERN = /\A[A-Za-z0-9-]{1,32}\z/
    DIRECT_PATH = "/index.php/apps/richdocuments/public"
    SHARE_PATH = %r{\A(?:/s|/index\.php/s)/[^/]+\z}

    module_function

    def extract(raw, base_url:)
      origin = parse_origin(base_url)
      return [] if origin.nil? || raw.blank?

      urls = {}
      raw.scan(%r{https://[^\s<>()\[\]]+}) do |candidate|
        offset = Regexp.last_match.begin(0)
        url = candidate.chomp(".,;:")
        parsed = parse_url(url, origin)
        urls[url] ||= parsed.merge(offset: offset) if parsed
      end
      urls.map { |url, parsed| parsed.merge(digest: digest(url)) }
    end

    def token_for(url, base_url:)
      parsed = parse_url(url.to_s, parse_origin(base_url))
      parsed && parsed[:token]
    end

    def digest(url)
      Digest::SHA256.hexdigest(url.to_s)
    end

    def parse_origin(base_url)
      uri = URI.parse(base_url.to_s)
      return nil unless uri.is_a?(URI::HTTPS) && uri.host.present?
      return nil if uri.path.present? && uri.path != "/"

      uri
    rescue URI::InvalidURIError
      nil
    end

    def parse_url(url, origin)
      return nil if origin.nil?

      uri = URI.parse(url)
      return nil unless uri.is_a?(URI::HTTPS)
      return nil unless uri.hostname&.casecmp?(origin.hostname) && uri.port == origin.port
      return nil if uri.userinfo || uri.fragment

      token = token_from(uri)
      return nil unless token&.match?(TOKEN_PATTERN)

      { url: url, token: token, form: uri.path == DIRECT_PATH ? :direct : :share }
    rescue URI::InvalidURIError
      nil
    end

    def token_from(uri)
      if uri.path == DIRECT_PATH
        parameters = URI.decode_www_form(uri.query.to_s)
        return nil unless parameters.map(&:first).uniq == ["shareToken"]

        parameters.to_h["shareToken"]
      elsif uri.path.match?(SHARE_PATH) && uri.query.nil?
        uri.path.split("/").last
      end
    end
  end
end
