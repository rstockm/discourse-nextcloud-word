# frozen_string_literal: true

RSpec.describe DiscourseNextcloudOffice::UploadSource do
  include OfficePackageHelpers
  fab!(:user)

  before do
    SiteSetting.authorized_extensions = "docx"
    File.open(office_fixture_path("upload.docx")) do |file|
      @upload = UploadCreator.new(file, "Source.docx").create_for(user.id)
    end
  end

  it "copies an external store result into a bounded temporary file and removes only that temporary file" do
    cached_path = office_fixture_path("upload.docx")
    store = stub(external?: true, download!: cached_path)
    Discourse.stubs(:store).returns(store)
    temp_path = nil
    described_class.open(@upload, user: user, format: "docx") do |source|
      temp_path = source.path
      expect(source.read).to eq(File.binread(cached_path))
      expect(temp_path).not_to eq(cached_path)
    end
    expect(File.exist?(temp_path)).to eq(false)
    expect(File.exist?(cached_path)).to eq(true)
  end

  it "rejects actual oversized bytes even when upload metadata understates the size" do
    Discourse.stubs(:store).returns(
      stub(external?: true, download!: office_fixture_path("upload.docx")),
    )
    SiteSetting.max_attachment_size_kb = 1
    @upload.update_columns(filesize: 1)
    before_files = Dir.glob(Rails.root.join("tmp/office-upload-*"))
    expect {
      described_class.open(@upload, user: user, format: "docx") { raise "must not yield" }
    }.to raise_error(DiscourseNextcloudOffice::RequestError) { |error|
      expect(error.error_code).to eq("file_too_large")
    }
    expect(Dir.glob(Rails.root.join("tmp/office-upload-*"))).to eq(before_files)
  end

  it "rejects source bytes that no longer match the stored upload identity" do
    Discourse.stubs(:store).returns(
      stub(external?: true, download!: office_fixture_path("upload.docx")),
    )
    @upload.update_columns(sha1: "0" * 40)
    expect {
      described_class.open(@upload, user: user, format: "docx") { raise "must not yield" }
    }.to raise_error(DiscourseNextcloudOffice::RequestError) { |error|
      expect(error.error_code).to eq("invalid_file_content")
    }
  end

  it "removes the temporary copy after a transfer exception while retaining the cached source" do
    cached_path = office_fixture_path("upload.docx")
    Discourse.stubs(:store).returns(stub(external?: true, download!: cached_path))
    temp_path = nil
    expect {
      described_class.open(@upload, user: user, format: "docx") do |source|
        temp_path = source.path
        raise DiscourseNextcloudOffice::RequestError.new(:operation_unknown, status: :bad_gateway)
      end
    }.to raise_error(DiscourseNextcloudOffice::RequestError)
    expect(File.exist?(temp_path)).to eq(false)
    expect(File.exist?(cached_path)).to eq(true)
  end
end
