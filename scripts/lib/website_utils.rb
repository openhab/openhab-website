# frozen_string_literal: true

require "English"
require "fileutils"

def verbose(message)
  puts message if $verbose
end

def clean_ignored_files(path, dry_run: false)
  return true unless Dir.exist?(path)

  # -f: Force (delete)
  # -n: Dry-run (show what would happen)
  # -d: Remove directories
  # -X: Remove ONLY ignored files
  # -q: Quiet (suppress output)

  mode = dry_run ? "-ndX" : "-fdXq"

  Dir.chdir(path) do
    puts "🧹 Cleaning ignored files in #{path} #{dry_run ? "(dry run)" : ""}..."
    output = `git clean #{mode}`
    puts output if dry_run
    $CHILD_STATUS.success?
  end
rescue Errno::ENOENT, Errno::EACCES => e
  puts "Error accessing #{path}: #{e.message}"
  false
end
