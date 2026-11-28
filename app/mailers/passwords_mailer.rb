class PasswordsMailer < ApplicationMailer
  # `base_url` (e.g. "http://localhost:4000") lets development emails link to the
  # server that was asked, whatever port it runs on. Production never passes it:
  # links come from APP_HOST, because trusting a request's Host header would let
  # someone forge a reset link.
  def reset(user, base_url = nil)
    @user = user
    uri = base_url && URI.parse(base_url)
    @url_options = uri ? { host: uri.host, port: uri.port, protocol: uri.scheme } : {}
    mail subject: "Reset your password", to: user.email
  end
end
