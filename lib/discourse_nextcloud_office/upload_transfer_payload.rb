# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class UploadTransferPayload < RequestPayload
    attr_reader :upload_id, :file_name, :file_type, :share_password, :operation_key

    def initialize(params)
      super(params, %w[upload_id destination])
    end

    def validate!
      raise invalid_parameters unless param_string(:destination) == "nextcloud"
      id = param_string(:upload_id)
      raise invalid_parameters unless id.match?(/\A[1-9][0-9]{0,17}\z/)
      raise invalid_parameters if @params[:file].present?
      @upload_id = id.to_i
      @file_type = parse_file_type(allow: OfficeFormat::UPLOAD_FORMATS)
      @file_name = FileName.normalize(param_string(:file_name), format: @file_type)
      @share_password = parse_share_password
      @operation_key = parse_operation_key
      self
    end
  end
end
