# frozen_string_literal: true

desc "Rewrite stored Nextcloud Office direct editor links to canonical share links"
task "nextcloud_office:migrate_share_links": :environment do
  dry_run = ENV["DRY_RUN"].to_s.match?(/\A(1|true|yes)\z/i)
  report = DiscourseNextcloudOffice::ShareLinkMigration.new(dry_run: dry_run).run
  prefix = dry_run ? "Dry run" : "Migrated"
  puts "#{prefix}: posts=#{report[:posts]} urls=#{report[:urls]} " \
         "bindings=#{report[:bindings]} detached=#{report[:detached]} failed=#{report[:failed]}"
end
