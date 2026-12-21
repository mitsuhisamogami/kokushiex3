module AnalyticsHelper
  PAGES = {
    'top' => '/', 'tests/selections' => '/tests/select',
    'tests' => '/tests', 'mini_tests' => '/mini_tests',
    'examinations' => '/examinations', 'scores' => '/scores',
    'dashboard' => '/dashboard', 'accounts' => '/account',
    'users/registrations' => '/registration', 'users/sessions' => '/login',
    'users/passwords' => '/password', 'terms' => '/terms'
  }.freeze

  def analytics_measurement_id
    Analytics.measurement_id
  end

  def analytics_page
    PAGES.fetch(controller_path, '/other')
  end

  def analytics_user_type
    return 'anonymous' unless user_signed_in?

    current_user.guest? ? 'guest' : 'member'
  end

  def analytics_event_marker(name:, parameters: {})
    return unless analytics_measurement_id

    data = { turbo_temporary: true, analytics_event: name, analytics_parameters: parameters.to_json }
    tag.div(hidden: true, data:)
  end
end
