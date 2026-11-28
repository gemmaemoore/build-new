require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup { @user = users(:one) }

  test "the request form renders" do
    get new_password_path
    assert_response :success
  end

  test "asking for a reset emails a working link" do
    assert_emails 1 do
      perform_enqueued_jobs { post passwords_path, params: { email: @user.email } }
    end
    assert_redirected_to login_path
    assert_match "instructions sent", flash[:notice]

    mail = ActionMailer::Base.deliveries.last
    assert_equal [ @user.email ], mail.to
    assert_includes mail.text_part.body.to_s, "within the next hour"
    token = mail.text_part.body.to_s[%r{/passwords/(\S+)/edit}, 1]
    get edit_password_path(token)
    assert_response :success
  end

  test "an unknown email looks the same and sends nothing" do
    assert_no_emails do
      perform_enqueued_jobs { post passwords_path, params: { email: "nobody@example.com" } }
    end
    assert_redirected_to login_path
    assert_match "instructions sent", flash[:notice]
  end

  test "email case and spaces do not matter" do
    assert_emails 1 do
      perform_enqueued_jobs { post passwords_path, params: { email: "  #{@user.email.upcase} " } }
    end
  end

  test "a new password works, and signs out other devices" do
    other_session = @user.sessions.create!(user_agent: "other phone", ip_address: "1.2.3.4")
    token = @user.password_reset_token
    patch password_path(token), params: { password: "brandnewpass1" }
    assert_redirected_to login_path
    assert_match "reset", flash[:notice]
    assert_not Session.exists?(other_session.id)

    post login_path, params: { email: @user.email, password: "brandnewpass1" }
    assert_redirected_to root_path
  end

  test "a too-short password is refused and nothing changes" do
    token = @user.password_reset_token
    patch password_path(token), params: { password: "short" }
    assert_redirected_to edit_password_path(token)
    assert @user.reload.authenticate("password")
  end

  test "a bad link sends you back to ask again" do
    get edit_password_path("garbage")
    assert_redirected_to new_password_path
    assert_match "invalid or has expired", flash[:alert]
  end

  test "a link stops working after an hour but not before" do
    token = @user.password_reset_token
    travel 59.minutes do
      get edit_password_path(token)
      assert_response :success
    end
    travel 61.minutes do
      get edit_password_path(token)
      assert_redirected_to new_password_path
    end
  end

  test "a link only works until the password has been changed" do
    token = @user.password_reset_token
    patch password_path(token), params: { password: "brandnewpass1" }
    get edit_password_path(token)
    assert_redirected_to new_password_path
  end

  test "the link uses the configured host, never the request's Host header" do
    perform_enqueued_jobs do
      post passwords_path, params: { email: @user.email }, headers: { "Host" => "evil.example.net" }
    end
    body = ActionMailer::Base.deliveries.last.text_part.body.to_s
    assert_includes body, "example.com/passwords/"
    assert_not_includes body, "evil.example.net"
  end

  test "a base url, when given, decides where the link points" do
    mail = PasswordsMailer.reset(@user, "http://localhost:4000")
    assert_includes mail.text_part.body.to_s, "http://localhost:4000/passwords/"
  end
end
