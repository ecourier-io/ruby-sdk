# Contributing to the eCourier Ruby SDK

Use Ruby 3.3 or later with Bundler and Git. From the repository root, run

```sh
bundle install
bundle exec rake
```

This runs RuboCop, documentation checks, Minitest, and a build and install of the gem in a temporary directory.
The tests open local sockets on 127.0.0.1. No API credentials are needed. To apply automatic formatting, run
`bundle exec rubocop -a lib test Gemfile Rakefile ecourier.gemspec`.

The external conformance fixtures are unavailable in this public repository. Without them the suite reports one skip.
A maintainer runs the additional tests before merging. Include a focused test with behavior changes, document public
names in YARD comments, and keep examples free of credentials. Report security issues as described in [Security](SECURITY.md).

## Maintainer checks

Set both variables to the local paths supplied with the release materials. The first is the root containing
the conformance directory. The second is the lock file.

```sh
CONFORMANCE_DIR=/path/to/checkout CONFORMANCE_LOCK=/path/to/lock bundle exec rake
```

Check the final fixture counts and confirm there are no failures, errors or skips. For a pinned checkout, the test
runner compares the Git revision and checks for local changes before running any fixture. An unpinned checkout
is for development only.

## Release

1. Confirm private vulnerability reporting is enabled on GitHub and configure RubyGems trusted publishing for
   `ecourier-io/ruby-sdk` and `publish.yml`. Verify the platform recognises the SDK and HTTP library tokens.
   For the first release, register `ecourier` on the RubyGems
   [Pending Trusted Publishers](https://rubygems.org/profile/oidc/pending_trusted_publishers) page.
   Leave the environment blank. Copy the numeric RubyGems account ID shown there into the GitHub Actions
   repository variable `RUBYGEMS_OWNER_ID` under Settings → Secrets and variables → Actions → Variables.
2. Complete independent review, resolve outstanding decisions, and run the maintainer command with fixtures on
   every supported Ruby version you have. Verify the public checks on Ruby 3.3, 3.4 and 4.0.
3. Check that the lock file has both a full commit and a platform release. Do not release if either is missing.
   Write GitHub release notes with both values, caller-visible changes and any security fixes. Explain that
   the platform release in the eCourier portal footer identifies the running version.
4. Publish a GitHub release with a new `v<version>` tag. The release workflow repeats the public checks,
   writes the version from the tag into the workflow copy of `lib/ecourier/version.rb`, builds the gem and
   publishes it with RubyGems trusted credentials. Keep `0.0.0` in the development tree.
5. Check the published gem's version and contents against the release. Release notes are the change history.
