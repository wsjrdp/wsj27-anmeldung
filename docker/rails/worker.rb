# Runs the task jobs:work, but ends at once after SIGTERM. The task sleeps up to 5 s before it reacts

require "#{Dir.pwd}/config/application"
require_relative "webpack_service"
require "rake"

Rake.load_rakefile("Rakefile")
Delayed::Worker.raise_signal_exceptions = :term
Rake::Task["jobs:work"].invoke
