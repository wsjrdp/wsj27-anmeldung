# Adds the menu with the web pages of the environment to the HTML pages of the app
class EnvironmentMenu
  SCRIPT = '<script src="/wsj-menu.js" defer></script>'
  FILES = {
    "/wsj-menu.js" => ["menu/menu.js", "text/javascript; charset=utf-8"],
    "/wsj-components.json" => ["components.json", "application/json"]
  }

  def initialize(app)
    @app = app
  end

  def call(env)
    file, type = FILES[env["PATH_INFO"]]
    return [200, {"content-type" => type, "cache-control" => "no-cache"}, [read(file)]] if file

    # The script cannot be added to a compressed page
    env.delete("HTTP_ACCEPT_ENCODING") if env["HTTP_ACCEPT"].to_s.include?("text/html")
    status, headers, body = @app.call(env)
    return [status, headers, body] unless page?(headers)

    headers.delete("content-length")
    [status, headers, [with_script(body)]]
  end

  private

  def read(file) = File.read(File.expand_path("../#{file}", __dir__))

  def page?(headers)
    headers["content-type"].to_s.start_with?("text/html") &&
      !headers["content-disposition"].to_s.start_with?("attachment") &&
      !headers["content-encoding"]
  end

  def with_script(body)
    page = +""
    body.each { |part| page << part }
    page.sub("</head>") { "#{SCRIPT}</head>" }
  ensure
    body.close if body.respond_to?(:close)
  end
end
