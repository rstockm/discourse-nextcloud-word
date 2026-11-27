# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class CollaborationEndPayload < RequestPayload
    attr_reader :url_digest, :expected_version, :expected_raw_digest, :operation_key

    def initialize(params)
      super(params, %w[url_digest expected_version expected_raw_digest post_id id])
    end

    def validate!
      digest = param_string(:url_digest)
      raise invalid_parameters unless digest.match?(/\A[0-9a-f]{64}\z/)
      @url_digest = digest
      @expected_version = integer_param(:expected_version)
      raw_digest = param_string(:expected_raw_digest)
      raise invalid_parameters unless raw_digest.match?(/\A[0-9a-f]{64}\z/)
      @expected_raw_digest = raw_digest
      @operation_key = parse_operation_key
      self
    end

    private

    def integer_param(key)
      value = @params[key]
      raise invalid_parameters unless value.is_a?(Integer) || value.is_a?(String)
      raise invalid_parameters if value.is_a?(String) && !value.match?(/\A[0-9]{1,9}\z/)

      integer = value.to_i
      raise invalid_parameters unless integer.positive?
      integer
    end
  end
end
