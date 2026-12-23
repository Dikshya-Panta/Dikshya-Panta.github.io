#!/usr/bin/env ruby
# frozen_string_literal: true

# scripts/check-site.rb
#
# Checks the source files and the built site (_site/) against the rules in CLAUDE.md (A1 to A7).
# It only reads. It never changes a file.
#
#   JEKYLL_ENV=production bundle exec jekyll build
#   bundle exec ruby scripts/check-site.rb              # exit code 1 if anything FAILs
#   bundle exec ruby scripts/check-site.rb --strict     # items that wait for a later phase fail too (use before go-live)
#   bundle exec ruby scripts/check-site.rb --verbose    # also list every PASS
#   bundle exec ruby scripts/check-site.rb --no-git     # skip the git history checks
#   bundle exec ruby scripts/check-site.rb --site=DIR   # check a build in another folder, so a running preview can stay up
#
# Levels
#   PASS   the rule holds
#   FAIL   a rule that applies today is broken (exit code 1)
#   WARN   worth a look, not a broken rule
#   LATER  belongs to a later phase of SITE_PLAN.md (for example statistics switched off); FAIL with --strict
#   INFO   a note, for example a TODO that waits for Dikshya
#
# This is a project tool, not part of the website. _config.yml keeps it out of the build (exclude: scripts/).

require 'date'
require 'digest'
require 'json'
require 'nokogiri'
require 'open3'
require 'set'
require 'uri'
require 'yaml'

ROOT    = File.expand_path('..', __dir__)
SITE    = File.expand_path(ARGV.find { |arg| arg.start_with?('--site=') }&.delete_prefix('--site=') || '_site', ROOT)
STRICT  = ARGV.include?('--strict')
VERBOSE = ARGV.include?('--verbose')
NO_GIT  = ARGV.include?('--no-git')

# SHA-256 of the share image that ships with the Academic Pages template (a card that says "Academic Pages").
TEMPLATE_OG_IMAGE_SHA256 = '3b5ae34df20de855ce9e7fb1a9332e9254c7b8afac71c77418ce18ad46bc7610'

# Pages whose body is generated from data with Liquid loops (the A3 exception). Every other page is plain
# Markdown and may only call an include from _includes/custom/.
GENERATED_PAGES = %w[publications.md talks.md blog.md videos.md cv.md sitemap.md tag-archive.html].freeze

# The URL each page file must serve. Any other page file <name> serves /<name>/ (A1).
PAGE_URL_EXCEPTIONS = { 'about' => '/', '404' => '/404.html', 'tag-archive' => '/tags/' }.freeze

# Front matter content model (A2). Keep in step with docs/content-model.md and the templates in CLAUDE.md.
PAGE_KEYS = %w[title permalink description last_modified_at author_profile layout sitemap redirect_from].freeze
COLLECTIONS = {
  'posts' => {
    dir: '_posts',
    url: ->(slug) { "/blog/#{slug}/" },
    required: %w[title permalink date last_modified_at description tags],
    optional: %w[related redirect_from]
  },
  'publications' => {
    dir: '_publications',
    url: ->(slug) { "/publications/#{slug}/" },
    required: %w[title collection permalink date last_modified_at description excerpt authors venue venue_type
                 paperurl citation keywords],
    optional: %w[volume issue pages doi pdf redirect_from]
  },
  'talks' => {
    dir: '_talks',
    url: ->(slug) { "/talks/#{slug}/" },
    required: %w[title collection permalink type date last_modified_at description authors venue location],
    optional: %w[event_id related_publication redirect_from]
  }
}.freeze
VENUE_TYPES = %w[journal conference report thesis].freeze
TALK_TYPES  = ['Poster', 'Conference presentation', 'Invited talk', 'Guest lecture', 'Webinar'].freeze

SLUG_PATTERN   = /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/
IMAGE_LIMIT    = 300 * 1024
TITLE_LIMIT    = 60
DESC_LIMIT     = 155
EMAIL_PATTERN  = /[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.(?!(?:png|jpe?g|gif|webp|svg|css|js)\b)[A-Za-z]{2,}/
PHONE_PATTERN  = /(?<![\d.])(?:\+?1[-.\s]?)?\(?\d{3}\)?[-.\s]\d{3}[-.\s]\d{4}(?![\d.])/
STREET_PATTERN = /\b\d{1,5}\s+(?:[A-Z][a-z]+\s+){1,3}(?:Street|St\.|Avenue|Ave\.?|Road|Rd\.|Drive|Lane|Ln\.|Boulevard|Blvd\.?)(?=\W|\z)/

# ------------------------------------------------------------------------------------------ reporting

$entries = []
$group = 'General'

def section(name) = ($group = name)
def record(level, text) = $entries << [level, $group, text]
def ok(text) = record(:ok, text)
def bad(text) = record(:fail, text)
def note(text) = record(:warn, text)
def info(text) = record(:info, text)
def later(text) = record(STRICT ? :fail : :later, text)
def check(condition, pass_text, fail_text) = condition ? ok(pass_text) : bad(fail_text)

LEVEL_LABEL = { ok: 'PASS ', fail: 'FAIL ', warn: 'WARN ', info: 'INFO ', later: 'LATER' }.freeze

def print_report
  $entries.group_by { |_, group, _| group }.each do |group, entries|
    counts = entries.map(&:first).tally
    puts "\n== #{group}  (#{counts.map { |level, n| "#{n} #{level}" }.join(', ')})"
    entries.each do |level, _, text|
      next if level == :ok && !VERBOSE

      puts "  #{LEVEL_LABEL[level]}  #{text}"
    end
  end
  totals = $entries.map(&:first).tally
  puts format("\nTotal: %<ok>d passed, %<fail>d failed, %<warn>d warnings, %<later>d waiting for a later phase, %<info>d notes",
              ok: totals.fetch(:ok, 0), fail: totals.fetch(:fail, 0), warn: totals.fetch(:warn, 0),
              later: totals.fetch(:later, 0), info: totals.fetch(:info, 0))
  puts 'Result: ' + (totals.fetch(:fail, 0).zero? ? 'no rule is broken.' : 'fix the FAIL lines above.')
  exit(totals.fetch(:fail, 0).zero? ? 0 : 1)
end

# ------------------------------------------------------------------------------------------ helpers

def read_text(path) = File.read(path, encoding: 'UTF-8')
def rel(path) = path.delete_prefix("#{ROOT}/")

def blank?(value)
  value.nil? || (value.respond_to?(:empty?) && value.empty?) || value.to_s.strip.empty?
end

def load_yaml(path)
  YAML.safe_load(read_text(path), permitted_classes: [Date, Time], aliases: true) || {}
end

FRONT_MATTER = /\A---[ \t]*\r?\n(.*?)\r?\n---[ \t]*(?:\r?\n|\z)(.*)\z/m

def parse_source(path)
  text = read_text(path)
  match = FRONT_MATTER.match(text)
  return { path: path, front: nil, body: text } unless match

  { path: path, front: YAML.safe_load(match[1], permitted_classes: [Date, Time], aliases: true) || {}, body: match[2] }
rescue Psych::Exception => e
  { path: path, front: nil, body: '', error: e.message }
end

def iso_date?(value)
  value.is_a?(Date) || (value.is_a?(String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/) && !(Date.iso8601(value) rescue nil).nil?)
end

CONFIG   = load_yaml(File.join(ROOT, '_config.yml'))
IDENTITY = load_yaml(File.join(ROOT, '_data', 'identity.yml'))
NAV      = load_yaml(File.join(ROOT, '_data', 'navigation.yml'))
ORIGIN   = CONFIG['url'].to_s.chomp('/')
HOST     = URI(ORIGIN).host

# ------------------------------------------------------------------------------------------ A7 hygiene

def check_repo_hygiene
  section 'A7 Repo hygiene'
  ignored = read_text(File.join(ROOT, '.gitignore')).lines.map { |line| line.strip.delete_prefix('/') }
  %w[_inbox/ SITE_PLAN.md .claude/settings.local.json _site/].each do |entry|
    check(ignored.include?(entry), ".gitignore lists #{entry}", ".gitignore is missing #{entry}")
  end
  excluded = Array(CONFIG['exclude']).map { |entry| entry.to_s.chomp('/') }
  %w[CLAUDE.md SITE_PLAN.md docs _inbox README.md].each do |entry|
    check(excluded.include?(entry), "_config.yml exclude lists #{entry}", "_config.yml exclude is missing #{entry}")
  end
  cname = File.join(ROOT, 'CNAME')
  check(File.file?(cname) && read_text(cname).strip == HOST, "CNAME holds #{HOST}", "CNAME is missing or does not hold #{HOST}")
  check(ORIGIN == 'https://dikshyapanta.com', "_config.yml url is #{ORIGIN}", "_config.yml url is #{ORIGIN.inspect}, expected https://dikshyapanta.com")
  check(blank?(CONFIG['baseurl']), 'baseurl is empty (site served from the domain root)', "baseurl is #{CONFIG['baseurl'].inspect}, expected empty")

  published = %w[CLAUDE.md SITE_PLAN.md README.md docs scripts _inbox Gemfile Gemfile.lock .github .gitignore].select do |name|
    File.exist?(File.join(SITE, name))
  end
  check(published.empty?, 'no private or development file is published in _site', "published by mistake: #{published.join(', ')}")
end

def git(*args)
  output, status = Open3.capture2e('git', '-C', ROOT, *args)
  [output.strip, status.success?]
end

def check_git
  section 'Git identity and history (CLAUDE.md rule 7, plus A7)'
  return info('skipped (--no-git)') if NO_GIT

  _, inside = git('rev-parse', '--is-inside-work-tree')
  return info('not a git repository, nothing to check') unless inside

  name, = git('config', 'user.name')
  email, = git('config', 'user.email')
  check(name == IDENTITY['name'], "git user.name is #{name}", "git user.name is #{name.inspect}, expected #{IDENTITY['name']}")
  check(email.end_with?('@users.noreply.github.com'), 'git user.email is the GitHub no-reply address',
        "git user.email is #{email.inspect}, expected a ...@users.noreply.github.com address")

  history, = git('log', '--format=%h%x1f%an%x1f%ae%x1f%cn%x1f%ce%x1f%B%x1e')
  commits = history.split("\x1e").map(&:strip).reject(&:empty?).map { |record| record.split("\x1f", 6) }
  commits.each do |hash, author, author_email, committer, committer_email, message|
    unless author == IDENTITY['name'] && author_email.end_with?('@users.noreply.github.com')
      bad("commit #{hash} is authored by #{author} <#{author_email}>")
    end
    unless committer == IDENTITY['name'] && committer_email.end_with?('@users.noreply.github.com')
      bad("commit #{hash} is committed by #{committer} <#{committer_email}>")
    end
    bad("commit #{hash} has a Co-Authored-By or Generated-with line") if message.to_s.match?(/co-authored-by|generated with|\u{1F916}/i)
  end
  ok("#{commits.size} commits checked: author, committer, and no trailers") if $entries.none? { |level, group, _| level == :fail && group == $group }

  tracked, = git('ls-files')
  forbidden = tracked.lines.map(&:strip).grep(%r{\A(?:_inbox/|_site/|SITE_PLAN\.md\z|\.claude/settings\.local\.json\z|\.env)})
  check(forbidden.empty?, 'no private file is tracked by git', "tracked by git but must stay private: #{forbidden.join(', ')}")
end

# ------------------------------------------------------------------------------------------ A4 one source

def check_identity_mirror
  section 'A4 One source for each fact (identity.yml and the author block in _config.yml)'
  author = CONFIG['author'] || {}
  profiles = IDENTITY['profiles'] || {}
  pairs = {
    'site title' => [CONFIG['title'], IDENTITY['name']],
    'author name' => [author['name'], IDENTITY['name']],
    'author bio' => [author['bio'], "#{IDENTITY['title']} in #{IDENTITY['field']}"],
    'author location' => [author['location'], IDENTITY['location']],
    'author employer' => [author['employer'], IDENTITY['organization']],
    'author email' => [author['email'], IDENTITY['email']],
    'ORCID' => [author['orcid'], profiles['orcid']],
    'Google Scholar' => [author['googlescholar'], profiles['google_scholar']],
    'ResearchGate' => [author['researchgate'], profiles['researchgate']],
    'Semantic Scholar' => [author['semantic'].to_s, profiles['semantic_scholar'].to_s],
    'GitHub' => [author['github'], profiles['github'].to_s.split('/').last],
    'LinkedIn' => [author['linkedin'], profiles['linkedin'].to_s.split('/').last]
  }
  pairs.each do |label, (in_config, in_identity)|
    check(in_config == in_identity, "#{label} matches", "#{label} differs: _config.yml has #{in_config.inspect}, identity.yml has #{in_identity.inspect}")
  end
  check(IDENTITY['name'] == 'Dikshya Panta', 'name is spelled Dikshya Panta', "identity.yml name is #{IDENTITY['name'].inspect}")
  check(IDENTITY['email'] == author['email'] && !IDENTITY['email'].to_s.empty?, 'one public contact email', 'public contact email is missing or inconsistent')

  unless blank?(IDENTITY['headshot'])
    check(File.file?(File.join(ROOT, IDENTITY['headshot'])), "headshot file exists (#{IDENTITY['headshot']})", "headshot file #{IDENTITY['headshot']} is missing")
    check(!blank?(IDENTITY['headshot_alt']), 'headshot has alt text', 'headshot_alt is empty')
    small = blank?(IDENTITY['headshot_small']) ? IDENTITY['headshot'] : IDENTITY['headshot_small']
    check(File.file?(File.join(ROOT, small)), "sidebar photo exists (#{small})", "sidebar photo #{small} is missing")
    check(author['avatar'] == small.delete_prefix('images/'), 'sidebar avatar is the headshot',
          "sidebar avatar #{author['avatar'].inspect} is not the headshot (expected #{small.delete_prefix('images/')})")
  end

  # Gaps that wait for Dikshya. They are notes, not failures.
  %w[headshot themes one_liner bio_short bio_medium bio_long].each do |key|
    info("identity.yml #{key} is empty (waiting for Dikshya)") if blank?(IDENTITY[key])
  end
  %w[semantic_scholar youtube].each do |key|
    info("identity.yml profiles.#{key} is empty (waiting for Dikshya)") if blank?(profiles[key])
  end
  check_positioning_text
end

# The canonical one-liner (SITE_PLAN section 3) names every research theme, and the long bio opens with it, because the
# home page shows the long bio alone.
def check_positioning_text
  themes = Array(IDENTITY['themes']).map(&:to_s)
  one_liner = IDENTITY['one_liner'].to_s
  bio_long = IDENTITY['bio_long'].to_s
  check(themes.size.between?(2, 3), "#{themes.size} research themes", "identity.yml lists #{themes.size} research themes (2 or 3 expected)") unless themes.empty?
  return if one_liner.empty?

  pattern = "#{IDENTITY['name']} is a #{IDENTITY['title']} in #{IDENTITY['field']} at the #{IDENTITY['organization']} whose research focuses on "
  check(one_liner.start_with?(pattern), 'the one-liner follows the canonical pattern', "the one-liner must start with #{pattern.inspect}")
  missing = themes.reject { |theme| one_liner.downcase.include?(theme.downcase) }
  check(missing.empty?, 'the one-liner names every research theme', "the one-liner does not name: #{missing.join(', ')}")
  return if bio_long.empty?

  check(bio_long.start_with?(one_liner), 'the long bio opens with the one-liner', 'bio_long must open with the exact one-liner, because the home page shows bio_long alone')
end

# ------------------------------------------------------------------------------------------ sources

def plain_markdown_problems(body)
  include_line = %r{\A[ \t]*\{%-?[ \t]*include[ \t]+custom/[a-z0-9-]+\.html[^%\n]*-?%\}[ \t]*\z}
  text = body.lines.reject { |line| line.chomp.match?(include_line) }.join
  text = text.gsub(/^(```|~~~).*?^\1[ \t]*$/m, '')          # fenced code, for example BibTeX
  text = text.gsub(/`[^`\n]*`/, '')                          # inline code
  problems = []
  # Hidden notes are written as [id]: # (text). kramdown shows the note on the page if the text holds a
  # quote mark or a bracket, so those are not allowed inside a note.
  text.scan(/^\[[^\]\n]+\]:[ \t]*#[ \t]*\((.*)\)[ \t]*$/).flatten.each do |note_text|
    problems << "hidden note #{note_text[0, 30].inspect} holds a quote mark or bracket, so kramdown would show it" if note_text.match?(/["'()]/)
  end
  text = text.gsub(/^\[[^\]\n]+\]:[ \t]*#[ \t]*\(.*\)[ \t]*$/, '')
  problems << 'raw HTML tag' if text.match?(%r{</?(?!(?:https?|mailto|ftp):)[A-Za-z][A-Za-z0-9-]*(?:[ \t][^<>\n]*)?/?>})
  problems << 'HTML comment (write hidden notes as [todo-id]: # (text))' if text.include?('<!--')
  problems << 'Liquid code other than an include from _includes/custom/' if text.match?(/\{%|\{\{/)
  problems << 'kramdown attribute list' if text.match?(/\{:[^}\n]*\}/)
  problems << 'inline style' if text.match?(/\sstyle\s*=/)
  problems
end

def load_sources
  sources = []
  Dir.glob('*', base: File.join(ROOT, '_pages')).sort.each do |name|
    path = File.join(ROOT, '_pages', name)
    sources << parse_source(path).merge(kind: 'pages', name: name) if File.file?(path)
  end
  COLLECTIONS.each do |kind, spec|
    Dir.glob('*.md', base: File.join(ROOT, spec[:dir])).sort.each do |name|
      sources << parse_source(File.join(ROOT, spec[:dir], name)).merge(kind: kind, name: name)
    end
  end
  sources
end

def check_page_source(src)
  label = rel(src[:path])
  front = src[:front]
  base = File.basename(src[:path], '.*')
  expected_url = PAGE_URL_EXCEPTIONS.fetch(base, "/#{base}/")
  check(front['permalink'] == expected_url, "#{label}: permalink is #{expected_url}", "#{label}: permalink is #{front['permalink'].inspect}, expected #{expected_url}")
  unknown = front.keys - PAGE_KEYS
  check(unknown.empty?, "#{label}: front matter fields are in the content model", "#{label}: fields not in the content model: #{unknown.join(', ')}")
  missing = %w[title permalink description last_modified_at].select { |key| blank?(front[key]) }
  check(missing.empty?, "#{label}: title, description and last_modified_at present", "#{label}: missing #{missing.join(', ')}")
  check(front['title'].to_s.length <= TITLE_LIMIT, "#{label}: title within #{TITLE_LIMIT} characters", "#{label}: title is #{front['title'].to_s.length} characters (limit #{TITLE_LIMIT})")
  check(front['description'].to_s.length <= DESC_LIMIT, "#{label}: description within #{DESC_LIMIT} characters", "#{label}: description is #{front['description'].to_s.length} characters (limit #{DESC_LIMIT})")
  check(blank?(front['last_modified_at']) || iso_date?(front['last_modified_at']), "#{label}: last_modified_at is YYYY-MM-DD", "#{label}: last_modified_at must be YYYY-MM-DD")
  return if GENERATED_PAGES.include?(File.basename(src[:path]))

  problems = plain_markdown_problems(src[:body])
  check(problems.empty?, "#{label}: plain Markdown (A3)", "#{label}: not plain Markdown (A3): #{problems.join('; ')}")
end

def check_collection_source(src, spec, slugs)
  label = rel(src[:path])
  front = src[:front]
  kind = src[:kind]
  match = src[:name].match(/\A(\d{4}-\d{2}-\d{2})-(.+)\.md\z/)
  unless match
    bad("#{label}: file name must be YYYY-MM-DD-<slug>.md")
    return
  end
  file_date, slug = match.captures
  slugs[slug] << label
  check(slug.match?(SLUG_PATTERN), "#{label}: slug is lowercase words with hyphens", "#{label}: slug #{slug.inspect} must be lowercase letters, digits and hyphens")
  bad("#{label}: slug contains a full date; the date belongs in the file name only") if slug.match?(/\d{4}-\d{2}-\d{2}/)
  note("#{label}: slug contains a year; slugs never change, so keep it only if it is part of the name") if slug.match?(/(?<!\d)(?:19|20)\d{2}(?!\d)/)
  words = slug.split('-').size
  note("#{label}: slug has #{words} words (A1 asks for 3 to 6)") unless (3..6).cover?(words)
  expected_url = spec[:url].call(slug)
  check(front['permalink'] == expected_url, "#{label}: permalink is #{expected_url}", "#{label}: permalink is #{front['permalink'].inspect}, expected #{expected_url}")
  check(front['date'].to_s[0, 10] == file_date && iso_date?(front['date']), "#{label}: date matches the file name", "#{label}: date #{front['date'].inspect} does not match the file name date #{file_date}")

  unknown = front.keys - spec[:required] - spec[:optional]
  check(unknown.empty?, "#{label}: front matter fields are in the content model", "#{label}: fields not in the content model: #{unknown.join(', ')}")
  missing = spec[:required].select { |key| blank?(front[key]) }
  check(missing.empty?, "#{label}: required fields present", "#{label}: missing or empty: #{missing.join(', ')}")
  check(blank?(front['last_modified_at']) || iso_date?(front['last_modified_at']), "#{label}: last_modified_at is YYYY-MM-DD", "#{label}: last_modified_at must be YYYY-MM-DD")
  check(front['description'].to_s.length <= DESC_LIMIT, "#{label}: description within #{DESC_LIMIT} characters", "#{label}: description is #{front['description'].to_s.length} characters (limit #{DESC_LIMIT})")
  if kind == 'publications'
    if front['title'].to_s.length > TITLE_LIMIT
      ok("#{label}: full paper title of #{front['title'].to_s.length} characters (accepted: long paper titles are fine, docs/content-model.md)")
    end
  else
    check(front['title'].to_s.length <= TITLE_LIMIT, "#{label}: title within #{TITLE_LIMIT} characters", "#{label}: title is #{front['title'].to_s.length} characters (limit #{TITLE_LIMIT})")
  end
  check_collection_fields(label, front, kind)

  problems = plain_markdown_problems(src[:body])
  check(problems.empty?, "#{label}: plain Markdown (A3)", "#{label}: not plain Markdown (A3): #{problems.join('; ')}")
  check_collection_body(label, src[:body], kind)
end

def check_collection_fields(label, front, kind)
  Array(front['authors']).each do |author|
    bad("#{label}: author #{author.inspect} must be spelled exactly Dikshya Panta") if author.to_s.match?(/panta/i) && author != 'Dikshya Panta'
  end
  if %w[publications talks].include?(kind)
    check(front['collection'] == kind, "#{label}: collection is #{kind}", "#{label}: collection must be #{kind}")
    check(Array(front['authors']).include?('Dikshya Panta'), "#{label}: lists Dikshya Panta as an author", "#{label}: authors must include Dikshya Panta")
  end
  front.each do |key, value|
    next if key == 'citation'

    bad("#{label}: #{key} contains HTML; only citation may use <i>") if value.is_a?(String) && value.match?(/<[^>]+>/)
  end
  case kind
  when 'publications'
    check(VENUE_TYPES.include?(front['venue_type']), "#{label}: venue_type is valid", "#{label}: venue_type must be one of #{VENUE_TYPES.join(', ')}")
    # A DOI is optional (a thesis or a report has none), but when there is one it must be well formed and cited.
    unless blank?(front['doi'])
      check(front['doi'].to_s.match?(%r{\A10\.\d{4,9}/\S+\z}), "#{label}: doi looks like a DOI", "#{label}: doi #{front['doi'].inspect} is not in the form 10.xxxx/xxxxx")
      note("#{label}: citation does not contain the DOI link") unless front['citation'].to_s.include?("https://doi.org/#{front['doi']}")
    end
    check(front['paperurl'].to_s.start_with?('https://'), "#{label}: paperurl is https", "#{label}: paperurl must start with https://")
    check(Array(front['keywords']).size >= 3, "#{label}: three or more keywords", "#{label}: keywords should hold at least three terms")
    unless blank?(front['pdf'])
      check(File.file?(File.join(ROOT, front['pdf'].to_s.delete_prefix('/'))), "#{label}: pdf file exists", "#{label}: pdf #{front['pdf']} is not in files/")
    end
  when 'talks'
    check(TALK_TYPES.include?(front['type']), "#{label}: type is valid", "#{label}: type must be one of #{TALK_TYPES.join(', ')}")
  end
end

def check_collection_body(label, body, kind)
  headings = body.scan(/^## (.+?)\s*$/).flatten
  case kind
  when 'publications'
    %w[Summary].each { |h| check(headings.include?(h), "#{label}: has ## #{h}", "#{label}: missing ## #{h}") }
    ['Key findings', 'Abstract', 'Cite this', 'Links'].each { |h| check(headings.include?(h), "#{label}: has ## #{h}", "#{label}: missing ## #{h}") }
    check(body.include?('```bibtex'), "#{label}: has a BibTeX block", "#{label}: missing the ```bibtex block under ## Cite this")
  when 'posts'
    words = body.split.size
    note("#{label}: #{words} words (posts run 150 to 400)") unless (150..400).cover?(words)
  end
end

def check_sources
  section 'A1/A2/A3/A6 Source files and front matter'
  sources = load_sources
  slugs = Hash.new { |hash, key| hash[key] = [] }
  permalinks = Hash.new { |hash, key| hash[key] = [] }

  sources.each do |src|
    label = rel(src[:path])
    if src[:error]
      bad("#{label}: front matter does not parse (#{src[:error]})")
      next
    end
    if src[:front].nil?
      bad("#{label}: no front matter, so Jekyll would publish it as a raw file")
      next
    end
    permalinks[src[:front]['permalink']] << label unless blank?(src[:front]['permalink'])
    if src[:kind] == 'pages'
      check_page_source(src)
      slugs[File.basename(src[:path], '.*')] << label unless PAGE_URL_EXCEPTIONS.key?(File.basename(src[:path], '.*'))
    else
      check_collection_source(src, COLLECTIONS.fetch(src[:kind]), slugs)
    end
  end

  duplicates = permalinks.select { |_, files| files.size > 1 }
  check(duplicates.empty?, "#{permalinks.size} permalinks, all unique", "duplicate permalinks: #{duplicates.map { |url, files| "#{url} (#{files.join(', ')})" }.join('; ')}")
  clashes = slugs.select { |_, files| files.size > 1 }
  check(clashes.empty?, 'slugs are unique across the site', "slug used twice: #{clashes.map { |slug, files| "#{slug} (#{files.join(', ')})" }.join('; ')}")

  check_cross_links(sources)
  todo_inventory
end

def check_cross_links(sources)
  known = sources.filter_map { |src| src[:front] && src[:front]['permalink'] }.to_set
  sources.each do |src|
    front = src[:front] || {}
    label = rel(src[:path])
    targets = Array(front['related']) + Array(front['related_publication'])
    targets.each do |target|
      check(known.include?(target.to_s), "#{label}: #{target} exists", "#{label}: links to #{target}, which is not a page of this site")
    end
    Array(front['redirect_from']).each do |old|
      redirects = File.join(ROOT, 'docs', 'redirects.md')
      check(File.file?(redirects) && read_text(redirects).include?(old.to_s), "#{label}: redirect #{old} is logged", "#{label}: redirect_from #{old} is not recorded in docs/redirects.md")
    end
  end
  publications = sources.select { |src| src[:kind] == 'publications' && src[:front] }
  talks = sources.select { |src| src[:kind] == 'talks' && src[:front] }
  talks.each do |talk|
    paper = publications.find { |pub| pub[:front]['permalink'] == talk[:front]['related_publication'] }
    next unless paper

    unless paper[:body].include?(talk[:front]['permalink'].to_s)
      note("#{rel(paper[:path])}: does not link back to the talk #{talk[:front]['permalink']} (add it under ## Presented at)")
    end
  end
end

def todo_inventory
  section 'TODO inventory (hidden from visitors; each waits for Dikshya)'
  files = %w[_pages _data _includes/custom _publications _talks _posts].flat_map do |dir|
    full = File.join(ROOT, dir)
    File.directory?(full) ? Dir.glob('*', base: full).sort.map { |name| File.join(full, name) }.select { |path| File.file?(path) } : []
  end
  files << File.join(ROOT, '_config.yml')
  count = 0
  files.each do |path|
    read_text(path).each_line.with_index(1) do |line, number|
      next unless line.match?(/\bTODO\b/)

      count += 1
      info("#{rel(path)}:#{number}  #{line.strip[0, 150]}")
    end
  end
  info('no TODO markers left') if count.zero?
end

# ------------------------------------------------------------------------------------------ docs

def check_docs
  section 'P1-12 Docs (every field and every custom file is listed with its WordPress equivalent)'
  %w[content-model customizations redirects].each do |name|
    check(File.file?(File.join(ROOT, 'docs', "#{name}.md")), "docs/#{name}.md exists", "docs/#{name}.md is missing")
  end
  model_path = File.join(ROOT, 'docs', 'content-model.md')
  custom_path = File.join(ROOT, 'docs', 'customizations.md')
  if File.file?(model_path)
    model = read_text(model_path)
    fields = (PAGE_KEYS + COLLECTIONS.values.flat_map { |spec| spec[:required] + spec[:optional] }).uniq
    missing = fields.reject { |field| model.include?("`#{field}`") }
    check(missing.empty?, "content-model.md lists all #{fields.size} front matter fields", "content-model.md does not list: #{missing.join(', ')}")
  end
  if File.file?(custom_path)
    customizations = read_text(custom_path)
    customs = Dir.glob('*', base: File.join(ROOT, '_includes', 'custom')).sort.map { |name| "_includes/custom/#{name}" }
    customs += ['scripts/check-site.rb']
    customs << IDENTITY['headshot'] unless blank?(IDENTITY['headshot'])
    missing = customs.reject { |path| customizations.include?(path) }
    check(missing.empty?, "customizations.md lists all #{customs.size} custom files", "customizations.md does not list: #{missing.join(', ')}")
  end
end

# ------------------------------------------------------------------------------------------ built site

Page = Struct.new(:url, :file, :doc, :html)

def page_url(relative)
  return '/' if relative == 'index.html'
  return "/#{relative.delete_suffix('index.html')}" if relative.end_with?('/index.html')

  "/#{relative}"
end

def load_pages
  Dir.glob('**/*.html', base: SITE).sort.reject { |name| name.start_with?('assets/') }.map do |name|
    html = read_text(File.join(SITE, name))
    Page.new(page_url(name), name, Nokogiri::HTML5(html), html)
  end
end

def internal_target(href, page_url)
  stripped = href.to_s.strip
  return nil if stripped.empty? || stripped.match?(/\A(?:mailto|tel|javascript|data|sms):/i)

  uri = URI.parse(stripped)
  if uri.host
    return :external unless uri.host == HOST
    return :insecure if uri.scheme == 'http'

    [uri.path.to_s.empty? ? '/' : uri.path, uri.fragment]
  elsif uri.scheme
    :external
  else
    joined = URI.join("#{ORIGIN}#{page_url}", stripped)
    [joined.path, joined.fragment]
  end
rescue URI::Error
  :malformed
end

def built_file(path)
  decoded = URI::DEFAULT_PARSER.unescape(path.to_s)
  target = File.join(SITE, decoded)
  return target if File.file?(target)

  index = File.join(target, 'index.html')
  File.directory?(target) && File.file?(index) ? index : nil
end

# The local preview runs on Windows and reads the working folder. GitHub builds the committed files on Linux. Two things
# therefore work on this computer and break once the site is published: a link whose letter case differs from the real
# file name (/Images/a.jpg for images/a.jpg, because Linux tells them apart), and a file that is on disk but was never
# committed (git ignores it, so GitHub never receives it).
BUILT_BY_THE_WORKFLOW = %w[assets/js/main.min.js].freeze # created by .github/workflows/jekyll.yml; git-ignored on purpose

def publishing_problem(built)
  return 'differs in letter case from the real file name (works on Windows, breaks on GitHub Pages)' unless exact_case?(built)
  return nil if NO_GIT || BUILT_BY_THE_WORKFLOW.include?(built)
  return nil unless File.file?(File.join(ROOT, built)) # made by Jekyll (assets/css/main.css), not copied from the repository

  tracked = tracked_files
  tracked.nil? || tracked.include?(built) ? nil : 'is a file on this computer that git does not track, so GitHub would not publish it'
end

def exact_case?(relative)
  $directory_names ||= {}
  current = SITE
  relative.split('/').all? do |segment|
    names = ($directory_names[current] ||= Dir.children(current))
    current = File.join(current, segment)
    names.include?(segment)
  end
end

def tracked_files
  return $tracked_files if defined?($tracked_files)

  listing, listed = git('ls-files')
  $tracked_files = listed ? Set.new(listing.lines.map(&:strip)) : nil
end

def check_built_site
  pages = load_pages
  section 'A6 Every page: title, description, canonical, one H1, headings, images'
  titles = Hash.new { |hash, key| hash[key] = [] }
  descriptions = Hash.new { |hash, key| hash[key] = [] }

  pages.each do |page|
    doc = page.doc
    url = page.url
    title = doc.at_css('title')&.text.to_s
    description = doc.at_css('meta[name="description"]')&.[]('content').to_s
    canonical = doc.at_css('link[rel="canonical"]')&.[]('href').to_s
    h1s = doc.css('h1')
    titles[title] << url
    descriptions[description] << url

    check(!title.empty?, "#{url}: has a <title>", "#{url}: no <title>")
    if title.length > TITLE_LIMIT
      source_title = h1s.first&.text.to_s
      if source_title.length > TITLE_LIMIT
        ok("#{url}: <title> is #{title.length} characters because the paper title is long (accepted, docs/content-model.md)")
      elsif title.end_with?(" - #{IDENTITY['name']}")
        # A6 limits the page's own title to 60 characters; the theme then adds " - Dikshya Panta" (docs/content-model.md).
        note("#{url}: <title> is #{title.length} characters with the theme's ending; the title itself is #{source_title.length} (limit #{TITLE_LIMIT}), so search results may trim the end of the name")
      else
        bad("#{url}: <title> is #{title.length} characters (limit #{TITLE_LIMIT})")
      end
    end
    check(!description.empty?, "#{url}: has a meta description", "#{url}: no meta description")
    check(description.length <= DESC_LIMIT, "#{url}: description within #{DESC_LIMIT} characters", "#{url}: description is #{description.length} characters (limit #{DESC_LIMIT})")
    check(canonical == "#{ORIGIN}#{url}", "#{url}: canonical is #{ORIGIN}#{url}", "#{url}: canonical is #{canonical.inspect}, expected #{ORIGIN}#{url}")
    check(doc.at_css('html')&.[]('lang') == 'en', "#{url}: html lang is en", "#{url}: html lang is not en")
    check(h1s.size == 1, "#{url}: exactly one H1", "#{url}: #{h1s.size} H1 elements (expected 1)")

    content = doc.at_css('.page__content') || doc.at_css('.archive')
    if content
      levels = content.css('h2,h3,h4,h5,h6').map { |heading| heading.name[1].to_i }
      check(levels.empty? || levels.first == 2, "#{url}: body headings start at H2", "#{url}: body headings must start at H2 (found levels #{levels.uniq.join(', ')})")
      levels.each_cons(2) { |a, b| note("#{url}: heading level jumps from H#{a} to H#{b}") if b > a + 1 }
      content.css('img').each do |image|
        bad("#{url}: content image #{image['src']} has no width and height") if blank?(image['width']) || blank?(image['height'])
      end
    else
      note("#{url}: no .page__content block found, headings not checked")
    end
    doc.css('img').each do |image|
      bad("#{url}: image #{image['src']} has no alt attribute") if image['alt'].nil?
    end
    check(doc.at_css('meta[name="viewport"]'), "#{url}: has a viewport meta tag", "#{url}: no viewport meta tag")

    visible = doc.at_css('body')&.text.to_s
    leftovers = visible.scan(/\bTODO\b|INPUT NEEDED|Lorem ipsum|Liquid error|\{%|\{\{/).uniq
    check(leftovers.empty?, "#{url}: no placeholder or template text shows", "#{url}: placeholder text shows on the page: #{leftovers.join(', ')}")
  end
  titles.each { |title, urls| bad("same <title> on #{urls.join(', ')}") if urls.size > 1 && !title.empty? }
  descriptions.each { |text, urls| bad("same description on #{urls.join(', ')}") if urls.size > 1 && !text.empty? }
  ok("#{pages.size} built pages checked") if pages.any?

  check_structured_data(pages)
  check_search_and_sharing(pages)
  check_links(pages)
  check_sitemap(pages)
  check_navigation(pages)
  check_private_info(pages)
  check_images
  check_statistics(pages)
end

def check_structured_data(pages)
  section 'A6 JSON-LD (one block per page, never duplicates)'
  with_data = 0
  pages.each do |page|
    blocks = page.doc.css('script[type="application/ld+json"]')
    with_data += 1 unless blocks.empty?
    bad("#{page.url}: #{blocks.size} JSON-LD blocks (A6 allows one)") if blocks.size > 1
    blocks.each do |block|
      stamp = JSON.parse(block.text)['dateModified'].to_s
      timed = stamp.match?(/\A\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:Z|[+-]\d\d:\d\d)\z/)
      bad("#{page.url}: JSON-LD dateModified #{stamp.inspect} needs a time and time zone (Google Rich Results Test)") unless timed
      bad("#{page.url}: JSON-LD holds a raw less-than sign; seo-jsonld.html must escape it so text cannot close the script tag") if block.text.include?('<')
    rescue JSON::ParserError => e
      bad("#{page.url}: JSON-LD does not parse (#{e.message[0, 80]})")
    end
  end
  without = pages.select { |page| page.doc.css('script[type="application/ld+json"]').empty? }.map(&:url)
  check(without.empty?, "#{with_data} of #{pages.size} pages have exactly one JSON-LD block", "no JSON-LD on: #{without.join(', ')}")
end

# What search engines, Google Scholar, social networks and AI assistants read (P2-03 to P2-06, P3-01, P3-02).
AI_CRAWLERS = %w[GPTBot OAI-SearchBot ChatGPT-User ClaudeBot Claude-SearchBot Claude-User PerplexityBot Google-Extended
                 Applebot-Extended CCBot Meta-ExternalAgent].freeze
SHARING_TAGS = %w[og:title og:description og:url og:image og:type].freeze
VENUE_TAGS = %w[citation_journal_title citation_conference_title citation_dissertation_institution].freeze

def json_ld(page)
  block = page&.doc&.at_css('script[type="application/ld+json"]')
  block && JSON.parse(block.text)
rescue JSON::ParserError
  nil
end

def meta_contents(page, name) = page.doc.css("meta[name='#{name}']").map { |tag| tag['content'].to_s }

def check_search_and_sharing(pages)
  section 'Search, sharing and AI (structured data, Google Scholar tags, sharing tags, robots.txt, llms.txt)'
  by_url = pages.to_h { |page| [page.url, page] }
  papers = load_sources.select { |src| src[:kind] == 'publications' && src[:front] }.map { |src| src[:front] }

  home = json_ld(by_url['/'])
  person = home && home['mainEntity']
  check(home && home['@type'] == 'ProfilePage' && person && person['@type'] == 'Person' && person['name'] == IDENTITY['name'],
        "home: ProfilePage about #{IDENTITY['name']}", 'home: JSON-LD must be a ProfilePage whose mainEntity is the Person (P2-04)')
  profiles = (IDENTITY['profiles'] || {}).reject { |key, url| blank?(url) || key == 'usc_directory' }.values
  lacking = profiles - Array(person && person['sameAs'])
  check(lacking.empty?, "home: all #{profiles.size} profile links are in sameAs", "home: sameAs lacks #{lacking.join(', ')}")

  papers.each do |front|
    page = by_url[front['permalink']]
    next bad("#{front['permalink']}: not in the build") unless page

    data = json_ld(page)
    authors = Array(front['authors'])
    in_order = data && Array(data['author']).map { |author| author['name'] } == authors
    check(data && %w[ScholarlyArticle Thesis].include?(data['@type']) && in_order && !blank?(data['abstract']),
          "#{page.url}: structured data names every author in order and carries the abstract",
          "#{page.url}: JSON-LD must be a ScholarlyArticle or Thesis with every author in order and the abstract (P2-05)")
    check(meta_contents(page, 'citation_title') == [front['title']] && meta_contents(page, 'citation_author') == authors &&
          meta_contents(page, 'citation_publication_date').size == 1,
          "#{page.url}: Google Scholar title, authors and date", "#{page.url}: citation_title, citation_author or citation_publication_date does not match the front matter")
    check(VENUE_TAGS.sum { |name| meta_contents(page, name).size } == 1, "#{page.url}: Google Scholar venue", "#{page.url}: needs exactly one of #{VENUE_TAGS.join(', ')}")
    check(meta_contents(page, 'citation_doi') == [front['doi']].reject { |doi| blank?(doi) }, "#{page.url}: Google Scholar DOI", "#{page.url}: citation_doi does not match the front matter")
    check(meta_contents(page, 'citation_pdf_url').empty? == blank?(front['pdf']), "#{page.url}: citation_pdf_url only with a hosted PDF", "#{page.url}: citation_pdf_url must appear exactly when a PDF is hosted here")
  end

  untidy = pages.filter_map do |page|
    wrong = SHARING_TAGS.reject { |tag| page.doc.css("meta[property='#{tag}']").size == 1 }
    wrong << 'twitter:card' unless meta_contents(page, 'twitter:card').size == 1
    "#{page.url} (#{wrong.join(', ')})" unless wrong.empty?
  end
  check(untidy.empty?, "#{pages.size} pages have each sharing tag exactly once", "sharing tags missing or repeated: #{untidy.join('; ')}")

  math = pages.select { |page| page.html.include?('MathJax-script') != page.html.match?(/\\[(\[]/) }.map(&:url)
  check(math.empty?, 'the math script loads only on pages with a formula', "math script missing or not needed on: #{math.join(', ')}")

  card = File.join(ROOT, 'images', 'og-image.png')
  check(File.file?(card) && Digest::SHA256.file(card).hexdigest != TEMPLATE_OG_IMAGE_SHA256, 'the share image is our own card',
        'images/og-image.png is missing or still the template card that says "Academic Pages" (P2-03): run scripts/make-og-image.py')

  robots = File.join(SITE, 'robots.txt')
  rules = File.file?(robots) ? read_text(robots) : ''
  unnamed = AI_CRAWLERS.reject { |bot| rules.match?(/^User-agent:\s*#{Regexp.escape(bot)}\s*$/i) }
  open = rules.match?(/^Sitemap:\s*#{Regexp.escape(ORIGIN)}\/sitemap\.xml\s*$/i) && !rules.match?(/^Disallow:\s*\S/i)
  check(open && unnamed.empty?, 'robots.txt allows everyone, names the AI crawlers and points to the sitemap',
        "robots.txt is missing, blocks something, or does not name the sitemap or these crawlers: #{unnamed.join(', ')} (P3-01)")

  llms = File.join(SITE, 'llms.txt')
  guide = File.file?(llms) ? read_text(llms) : ''
  absent = papers.map { |front| "#{ORIGIN}#{front['permalink']}" }.reject { |url| guide.include?(url) }
  check(guide.include?(IDENTITY['one_liner'].to_s) && !guide.empty? && absent.empty?, "llms.txt has the one-liner and all #{papers.size} papers",
        "llms.txt is missing, lacks the one-liner, or lacks #{absent.join(', ')} (P3-02)")
end

def check_links(pages)
  section 'Internal links, anchors and reachability (every page within 3 clicks)'
  known = pages.to_h { |page| [page.url, page] }
  edges = Hash.new { |hash, key| hash[key] = Set.new }
  external = Set.new
  broken = []

  pages.each do |page|
    ids = page.doc.xpath('//@id').map(&:value).to_set
    page.doc.css('a[href], link[href], script[src], img[src], source[src], iframe[src]').each do |element|
      attribute = element['href'] || element['src']
      target = internal_target(attribute, page.url)
      case target
      when nil then next
      when :external
        external << attribute.strip if element.name == 'a'
      when :insecure then broken << "#{page.url}: #{attribute} uses http for this site"
      when :malformed then broken << "#{page.url}: #{attribute} is not a valid URL"
      else
        path, fragment = target
        if path == page.url && fragment
          next if fragment.empty? # href="#" is a valid link to the top of the page (the theme's disabled pager buttons)

          broken << "#{page.url}: anchor ##{fragment} does not exist on the page" unless ids.include?(fragment) || page.doc.at_css("a[name='#{fragment}']")
          next
        end
        file = built_file(path)
        if file.nil?
          broken << "#{page.url}: #{attribute} does not resolve to a file in _site"
          next
        end
        built = file.delete_prefix("#{SITE}/")
        problem = publishing_problem(built)
        broken << "#{page.url}: #{attribute} #{problem}" if problem
        if element.name == 'a' && known.key?(page_url(built))
          edges[page.url] << page_url(built)
          note("#{page.url}: link #{attribute} has no trailing slash (A1)") if !attribute.include?('.') && !path.end_with?('/') && path != '/'
        end
      end
    end
  end
  check(broken.empty?, "all internal links, scripts, images and styles resolve in the right letter case#{NO_GIT ? '' : ', and every copied file is tracked by git'} (#{pages.size} pages)",
                       "#{broken.size} broken: #{broken.first(12).join(' | ')}")
  info("#{external.size} external links (not fetched): #{external.to_a.sort.first(20).join(', ')}") unless external.empty?
  insecure = external.select { |link| link.start_with?('http://') }
  insecure.each { |link| note("external link over http: #{link}") }

  depth = { '/' => 0 }
  queue = ['/']
  until queue.empty?
    current = queue.shift
    edges[current].each do |next_url|
      next if depth.key?(next_url)

      depth[next_url] = depth[current] + 1
      queue << next_url
    end
  end
  pages.reject { |page| page.url == '/404.html' }.each do |page|
    level = depth[page.url]
    if level.nil?
      bad("#{page.url}: not reachable by links from the home page")
    elsif level > 3
      bad("#{page.url}: needs #{level} clicks from the home page (limit 3)")
    end
  end
  ok("every page is within 3 clicks of the home page (deepest: #{depth.values.max})") if $entries.none? { |level, group, _| level == :fail && group == $group }
end

def check_sitemap(pages)
  section 'A1 Sitemap URLs'
  path = File.join(SITE, 'sitemap.xml')
  unless File.file?(path)
    bad('no sitemap.xml in _site')
    return
  end
  locations = Nokogiri::XML(read_text(path)).remove_namespaces!.xpath('//url/loc').map { |loc| loc.text.strip }
  pattern = %r{\A/(?:(?:blog|publications|talks)/)?(?:[a-z0-9]+(?:-[a-z0-9]+)*/)?\z|\A/files/[a-z0-9][a-z0-9._-]*\.pdf\z}
  locations.each do |location|
    uri = URI.parse(location)
    bad("sitemap URL is not on #{ORIGIN}: #{location}") unless "#{uri.scheme}://#{uri.host}" == ORIGIN
    bad("sitemap URL does not follow the A1 pattern (lowercase, hyphens, trailing slash): #{location}") unless uri.path.match?(pattern)
    bad("sitemap URL does not exist in _site: #{location}") unless built_file(uri.path)
  end
  ok("#{locations.size} sitemap URLs follow the A1 patterns and exist") if $entries.none? { |level, group, _| level == :fail && group == $group }

  listed = locations.map { |location| URI.parse(location).path }.to_set
  pages.each do |page|
    next if page.url == '/404.html' || page.doc.at_css('meta[name="robots"][content*="noindex"]')

    check(listed.include?(page.url), "#{page.url}: is in the sitemap", "#{page.url}: is missing from the sitemap")
  end
end

def check_navigation(pages)
  section 'P1-05 Navigation (every menu link resolves)'
  known = pages.map(&:url).to_set
  items = Array(NAV['main'])
  items.each do |item|
    check(known.include?(item['url']), "menu: #{item['title']} -> #{item['url']}", "menu: #{item['title']} points to #{item['url']}, which is not a page")
  end
  home = pages.find { |page| page.url == '/' }
  if home
    menu_links = home.doc.css('#site-nav a').map { |link| URI.parse(link['href'].to_s).path rescue nil }.compact
    items.each do |item|
      check(menu_links.include?(item['url']), "menu shows #{item['title']}", "menu on the home page lacks #{item['title']}")
    end
  end
end

def check_private_info(pages)
  section 'Privacy (rule 8: email only, no phone, no street address)'
  allowed_email = IDENTITY['email'].to_s.downcase
  texts = pages.map { |page| [page.url, page.html] }
  %w[feed.xml sitemap.xml robots.txt redirects.json].each do |name|
    path = File.join(SITE, name)
    texts << ["/#{name}", read_text(path)] if File.file?(path)
  end
  found = []
  texts.each do |url, text|
    text.scan(EMAIL_PATTERN).each { |address| found << "#{url}: #{address}" unless address.downcase == allowed_email }
  end
  check(found.empty?, "only #{IDENTITY['email']} appears as an email address", "other email addresses on the site: #{found.uniq.first(8).join(' | ')}")
  phones = pages.flat_map do |page|
    page.doc.at_css('body')&.text.to_s.scan(PHONE_PATTERN).map { |match| "#{page.url}: #{match}" }
  end
  check(phones.empty?, 'no phone number on any page', "possible phone number: #{phones.first(5).join(' | ')}")
  streets = pages.flat_map do |page|
    page.doc.at_css('body')&.text.to_s.scan(STREET_PATTERN).map { |match| "#{page.url}: #{match}" }
  end
  check(streets.empty?, 'no street address on any page', "possible street address: #{streets.first(5).join(' | ')}")
end

def check_images
  section 'A6 Images under 300 KB'
  oversized = Dir.glob('images/**/*.{png,jpg,jpeg,gif,webp}', base: ROOT).select { |name| File.size(File.join(ROOT, name)) > IMAGE_LIMIT }
  check(oversized.empty?, 'every image in images/ is under 300 KB', "over 300 KB: #{oversized.join(', ')}")
  bad_names = Dir.glob('images/profile/*', base: ROOT).reject { |name| File.basename(name).match?(/\A[a-z0-9][a-z0-9._-]*\z/) }
  check(bad_names.empty?, 'image file names are lowercase and descriptive', "rename (lowercase, hyphens): #{bad_names.join(', ')}")
end

GOATCOUNTER_SRC = 'https://gc.zgo.at/count.v5.js'.freeze

def check_statistics(pages)
  section 'Visitor statistics (GoatCounter, decision D3; production builds only)'
  code = CONFIG['goatcounter_code'].to_s.strip
  return later('no visitor statistics: goatcounter_code in _config.yml is empty (P2-08, decision D3)') if code.empty?

  endpoint = "https://#{code}.goatcounter.com/count"
  normal = pages.reject { |page| page.html.match?(/http-equiv=["']?refresh/i) }
  wrong = normal.filter_map do |page|
    tags = page.doc.css('script[data-goatcounter]')
    next "#{page.url} (#{tags.size} scripts)" unless tags.size == 1

    tag = tags.first
    problems = []
    problems << "counts to #{tag['data-goatcounter']}" unless tag['data-goatcounter'] == endpoint
    problems << "loads #{tag['src']}" unless tag['src'] == GOATCOUNTER_SRC
    problems << 'no integrity hash' unless tag['integrity'].to_s.start_with?('sha384-') && tag['crossorigin'] == 'anonymous'
    problems << 'not async' unless tag.key?('async')
    "#{page.url} (#{problems.join(', ')})" unless problems.empty?
  end
  check(wrong.empty?, "all #{normal.size} pages count visits once, to #{code}.goatcounter.com, with the pinned script",
        "statistics script missing or wrong on #{wrong.size} page(s): #{wrong.first(5).join('; ')}")
  others = normal.select { |page| page.html.match?(/googletagmanager|google-analytics\.com|plausible\.io|cloudflareinsights/i) }.map(&:url)
  check(others.empty?, 'no other analytics on any page', "other analytics on #{others.first(5).join(', ')}")
end

# ------------------------------------------------------------------------------------------ run

home = File.join(SITE, 'index.html')
abort 'No _site/index.html. Build first: JEKYLL_ENV=production bundle exec jekyll build' unless File.file?(home)
unless read_text(home).include?("rel=\"canonical\" href=\"#{ORIGIN}/\"")
  abort "_site was not built for #{ORIGIN}. Rebuild with: JEKYLL_ENV=production bundle exec jekyll build"
end

check_repo_hygiene
check_git
check_identity_mirror
check_sources
check_docs
check_built_site
print_report
