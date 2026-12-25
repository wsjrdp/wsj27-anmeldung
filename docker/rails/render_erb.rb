# Renders the ERB assets for webpack with one Rails process, which ends when webpack does not need it.
# By default, rails-erb-loader starts Rails for each file, all at the same time
#
#   ruby render_erb.rb <script of the loader> <arguments of the script>
#   ruby render_erb.rb    # only starts Rails, to save time later

require "socket"

SOCKET = "/tmp/render-erb.sock"
IDLE_SECONDS = 15

def serve(server)
  while server.wait_readable(IDLE_SECONDS)
    answer(server.accept)
  end
  File.unlink(SOCKET)
  answer(server.accept) while server.wait_readable(0)
end

# In a process of its own, because the assets include modules into Object
def answer(client)
  return client.close if client.wait_readable && client.recv(1, Socket::MSG_PEEK).to_s.empty?

  Process.detach(fork do
    script, *arguments = first_line(client).split("\t")
    ARGV.replace(arguments)
    $stdin.reopen(client)
    $stdout.reopen(client)
    load script
    $stdout.flush
  rescue Exception => e # rubocop:disable Lint/RescueException
    warn e.full_message
  ensure
    exit!
  end)
  client.close
end

# gets would also read a part of the source into its buffer
def first_line(client)
  line = +""
  line << client.sysread(1) until line.end_with?("\n")
  line.chomp
end

def connect
  File.open("#{SOCKET}.lock", "w") do |lock|
    lock.flock(File::LOCK_EX)
    begin
      UNIXSocket.new(SOCKET)
    rescue Errno::ENOENT, Errno::ECONNREFUSED
      start_server
      UNIXSocket.new(SOCKET)
    end
  end
end

# The socket exists before Rails is ready, so that the clients only have to wait for the answer
def start_server
  File.unlink(SOCKET) if File.exist?(SOCKET)
  server = UNIXServer.new(SOCKET)
  Process.detach(spawn({"RENDER_ERB_FD" => server.fileno.to_s}, "bin/rails", "runner", __FILE__,
    :in => File::NULL, :out => :err, server.fileno => server.fileno))
  server.close
end

if ENV["RENDER_ERB_FD"]
  serve(UNIXServer.for_fd(ENV["RENDER_ERB_FD"].to_i))
elsif ARGV.empty?
  connect.close
else
  source = $stdin.read
  client = connect
  client.puts(ARGV.join("\t"))
  client.write(source)
  client.close_write
  rendered = client.read
  abort "render_erb.rb: no answer from Rails" if rendered.empty?
  print rendered
end
