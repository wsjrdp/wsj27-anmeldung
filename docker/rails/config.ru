# The rackup file of the server in the service rails, instead of config.ru of the core

require_relative "webpack_service"

# The thread that starts Puma keeps its database connection. The first code reload would wait 10 s for it
ActiveRecord::Base.connection_handler.clear_active_connections!(:all)

run Rails.application
