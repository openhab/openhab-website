# frozen_string_literal: true

# This will clone https://github.com/openhab/openhab-docs and migrate content into the website

require "optparse"
require "fileutils"
require "pathname"
require "uri"
require "open-uri"
require "json"

require_relative "lib/website_utils"

DOCS_REPO_URL = "https://github.com/openhab/openhab-docs"
DOCS_REPO_BRANCH = ENV.fetch("OH_DOCS_VERSION", "final").then { |v| (v.count(".") == 1) ? "#{v}.0" : v }

DOCS_CLONE = Pathname(".vitepress/openhab-docs")
DOCS_DST = Pathname("docs")
ADDONS_DST = Pathname("addons")
LOGOS_DST = Pathname("public/logos")

# Maps the add-on folders of openhab-docs to their destination folders in the website
ADDON_FOLDERS = {
  "automation" => "automation",
  "binding" => "bindings",
  "integration" => "integrations",
  "persistence" => "persistence",
  "transformation" => "transformations",
  "ui" => "ui",
  "voice" => "voice"
}.freeze

$verbose = false

options = {}
OptionParser.new do |opts|
  opts.banner = "Usage: prepare-website.rb [options]"
  opts.on("--no-clone", "Don't clone the openhab-docs repository, but use an existing clone if available") do
    options[:no_clone] = true
    verbose "➡️ no-clone: existing clone will be used"
  end

  opts.on("--docs-dir PATH", "Use a local openhab-docs checkout (e.g. your working tree) instead of cloning a branch") do |path|
    options[:docs_dir] = Pathname(path).expand_path
    verbose "➡️ docs-dir: #{options[:docs_dir]} will be used to build documentation"
  end

  opts.on("--skip-downloads", "Don't download the XSD files and the Javadoc") do
    options[:skip_downloads] = true
  end

  opts.on("--verbose", "Run the script with verbose output") do
    $verbose = true
  end

  opts.on("--prettify", "Run Prettier to format the generated JS files") do
    options[:prettify] = true
  end
end.parse!

if options[:docs_dir]
  # A local checkout is never cleaned or cloned, only processed
  DOCS_SRC = options[:docs_dir]
  raise "Cannot find openhab-docs checkout at #{DOCS_SRC}." unless (DOCS_SRC / "scripts/prepare-docs.rb").exist?

  puts "➡️ Generating docs from local openhab-docs checkout '#{DOCS_SRC}'"
  Dir.chdir(DOCS_SRC) do
    system("ruby scripts/prepare-docs.rb") || raise("Processing the docs with prepare-docs.rb failed.")
  end
else
  DOCS_SRC = DOCS_CLONE
  puts "➡️ Generating docs from openhab-docs branch '#{DOCS_REPO_BRANCH}'"

  if options[:no_clone] && DOCS_SRC.exist?
    puts "➡️ Re-using existing clone"
  else
    puts "🧹 Cleaning #{DOCS_SRC} ..."
    DOCS_SRC.rmtree if DOCS_SRC.exist?
    puts "➡️ Cloning repository #{DOCS_REPO_URL}/#{DOCS_REPO_BRANCH} into #{DOCS_SRC} 📦 ..."
    `git clone --depth 1 --branch #{DOCS_REPO_BRANCH} #{DOCS_REPO_URL} #{DOCS_SRC}`
  end

  raise "Cannot find openhab-docs repository directory. Please check if cloning was successful." unless DOCS_SRC.exist?
end

raise "Cannot find openhab-docs docs folder. Please check if the processing scripts ran successfully." unless (DOCS_SRC / "docs").exist?

clean_ignored_files(DOCS_DST)
clean_ignored_files(ADDONS_DST)

puts "➡️ Migrating logos"
LOGOS_DST.rmtree if LOGOS_DST.exist?
FileUtils.cp_r(DOCS_SRC / "images/addons", LOGOS_DST) if Dir.exist?(DOCS_SRC / "images/addons")

puts "➡️ Migrating iconsets"
ICONSETS_DST = Pathname("public/iconsets/classic")
ICONSETS_DST.rmtree if ICONSETS_DST.exist?
FileUtils.mkdir_p(ICONSETS_DST)
if Dir.exist?(DOCS_SRC / "docs/configuration/iconsets/classic/icons")
  FileUtils.cp_r(DOCS_SRC.join("docs/configuration/iconsets/classic/icons/."), ICONSETS_DST)
elsif Dir.exist?("docs/configuration/iconsets/classic/icons")
  FileUtils.cp_r(Pathname("docs/configuration/iconsets/classic/icons/."), ICONSETS_DST)
end

puts "➡️ Copying pre-processed docs from openhab-docs"
FileUtils.cp_r(DOCS_SRC.join("docs/."), DOCS_DST)

puts "➡️ Copying docs sidebar navigation from openhab-docs"
FileUtils.cp(DOCS_SRC / ".vuepress/docs-sidebar.js", ".vitepress/docs-sidebar.js")

# Pre-processed add-on docs are only available if fetch-external-content was run, e.g. not for a local checkout
puts "➡️ Copying pre-processed add-ons from openhab-docs"
ADDONS_DST.mkpath
ADDON_FOLDERS.each do |src, dst|
  src_dir = DOCS_SRC / "addons" / src
  if src_dir.directory?
    FileUtils.cp_r(src_dir.join("."), ADDONS_DST / dst)
  else
    verbose "   ⏩ #{src_dir} not found - skipping"
  end
end
FileUtils.rm_rf(ADDONS_DST.join("ui/org.openhab.ui"))

# Write arrays of addons by type to include in VuePress config.js
puts "➡️ Writing add-ons arrays to files for sidebar navigation"
%w[bindings persistence automation integrations transformations voice ui].each do |type|
  type_dir = ADDONS_DST / type

  module_exports = []
  if type_dir.directory?
    module_exports = type_dir.children.select(&:directory?)
                             .filter_map { |dir| extract_addon_metadata(dir, type) }
                             .sort_by { |_, title, _| title.downcase }
                             .map { |path, title, children| create_addon_entry(path, title, children) }
  end

  dest_file = ".vitepress/addons-#{type}.js"
  puts "   ↪️ Writing #{dest_file} (#{module_exports.size} items)"
  File.write(dest_file, "module.exports = #{JSON.generate(module_exports)}")
end

if options[:prettify]
  # Make it easier to read the generated JS files during development
  puts "➡️ Formatting the generated sidebar navigation files"
  system("npx prettier --write '.vitepress/addons-*.js' --print-width 300") # Format the generated JS files
end

if options[:skip_downloads]
  puts "⏩ Skipping XSD and Javadoc downloads"
else
  puts "➡️ Fetching the latest XSD files"
  SCHEMAS = [
    "https://raw.githubusercontent.com/openhab/openhab-core/main/bundles/org.openhab.core.addon/schema/addon-1.0.0.xsd",
    "https://raw.githubusercontent.com/openhab/openhab-core/main/bundles/org.openhab.core.addon/schema/addon-info-list-1.0.0.xsd",
    "https://raw.githubusercontent.com/openhab/openhab-core/main/bundles/org.openhab.core.thing/schema/update/update-description-1.0.0.xsd",
    "https://raw.githubusercontent.com/openhab/openhab-core/main/bundles/org.openhab.core.thing/schema/thing/thing-description-1.0.0.xsd",
    "https://raw.githubusercontent.com/openhab/openhab-core/main/bundles/org.openhab.core.config.core/schema/config-description-1.0.0.xsd"
  ].freeze

  SCHEMAS.each do |url|
    filename = File.basename(URI.parse(url).path)
    dest_path = "public/schemas/#{filename}"
    puts "   ↪️ Fetching #{dest_path}"
    URI.open(url) do |remote_file|
      File.binwrite(dest_path, remote_file.read)
    end
  end

  # Clean-Ups required for repeated local build
  verbose "🧹 Cleaning existing JavaDoc ..."
  FileUtils.rm Dir.glob("javadoc-latest.*"), force: true
  FileUtils.rm_rf("public/javadoc/latest")

  # Publish latest Javadoc
  puts "➡️ Downloading and extracting latest Javadoc from Jenkins"
  begin
    `wget -nv https://ci.openhab.org/job/openHAB-JavaDoc/lastSuccessfulBuild/artifact/target/javadoc-latest.tgz`
    if File.exist?("javadoc-latest.tgz")
      `tar xzvf javadoc-latest.tgz --strip 2 && mv apidocs/ public/javadoc/latest`
      FileUtils.rm "javadoc-latest.tgz"
      puts "✅ Downloaded and extracted Javadoc"
    else
      puts "⚠️ Could not download Javadoc - skipping"
    end
  rescue => e
    puts "⚠️ Javadoc download failed: #{e.message} - skipping"
  end
end

# Copy the thing-types.json file to the proper location
thing_types_src = DOCS_SRC / ".vuepress/thing-types.json"
if thing_types_src.exist?
  FileUtils.cp(thing_types_src, "public/thing-types.json")
  puts "✅ Copied Thing Types"
else
  puts "⏩ Thing Types not found - skipping"
end

puts "✅ Website prepared"
