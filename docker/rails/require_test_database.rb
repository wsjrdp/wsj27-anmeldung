# frozen_string_literal: true

# rspec loads this file first, see SPEC_OPTS in docker/rails/env. The specs delete data, so they must
# not run in the development database. The name is selected as in config/database.yml of the core.
name = ENV["RAILS_TEST_DB_NAME"] || ENV["RAILS_DB_NAME"] || "hitobito_test"
abort "Refusing to run specs: #{name} is not a test database. Set RAILS_TEST_DB_NAME." unless name.include?("test")
