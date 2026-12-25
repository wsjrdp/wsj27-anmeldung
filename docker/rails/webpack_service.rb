Rails.application.require_environment!

if Rails.env.development?
  # Without this host, Rails serves the assets from the disk and does not wait for webpack
  ENV.delete("WEBPACKER_DEV_SERVER_HOST") if ENV["WEBPACKER_DEV_SERVER_HOST"] == "webpack"

  # The service webpack compiles the assets. Without this, Rails also compiles them, during a request
  Webpacker::Compiler.prepend(Module.new { def compile = true })
end
