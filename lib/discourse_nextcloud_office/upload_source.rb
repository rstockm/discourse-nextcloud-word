# frozen_string_literal: true

require "tempfile"
require "digest"

module ::DiscourseNextcloudOffice
  class UploadSource
    def self.own!(id, user:)
      upload = Upload.find_by(id: id)
      own =
        upload && (upload.user_id == user.id || UserUpload.exists?(user_id: user.id, upload_id: id))
      visible =
        upload && (upload.access_control_post_id.blank? || user.guardian.can_see_upload?(upload))
      raise RequestError.new(:upload_not_available, status: :not_found) unless own && visible
      upload
    end

    def self.open(upload, user:, format:)
      actual_format = File.extname(upload.original_filename).delete_prefix(".").downcase
      unless actual_format == format && OfficeFormat::UPLOAD_FORMATS.include?(format)
        raise RequestError.new(:file_extension_mismatch, status: :unsupported_media_type)
      end
      Limits.assert_upload_allowed!(format, user: user)
      max_bytes = Limits.max_file_bytes
      if upload.filesize > max_bytes
        raise RequestError.new(:file_too_large, status: :payload_too_large)
      end
      store = Discourse.store
      path =
        (
          if store.external?
            store.download!(upload, max_file_size_kb: max_bytes)
          else
            store.path_for(upload)
          end
        )
      unless path && File.file?(path)
        raise RequestError.new(:upload_not_available, status: :not_found)
      end

      Tempfile.create(["office-upload-", ".#{format}"], Rails.root.join("tmp")) do |temp|
        temp.binmode
        File.open(path, "rb") do |input|
          while (chunk = input.read([64.kilobytes, max_bytes + 1 - temp.size].min))
            temp.write(chunk)
            if temp.size > max_bytes
              raise RequestError.new(:file_too_large, status: :payload_too_large)
            end
          end
        end
        temp.flush
        unless Digest::SHA1.file(temp.path).hexdigest == upload.sha1
          raise RequestError.new(:invalid_file_content, status: :unsupported_media_type)
        end
        PackageValidator.validate!(temp, format: format)
        temp.rewind
        yield temp
      end
    rescue FileStore::DownloadError, Errno::ENOENT, Errno::EACCES
      raise RequestError.new(:upload_not_available, status: :not_found), cause: nil
    end
  end
end
