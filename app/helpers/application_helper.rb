# ApplicationHelper methods are available in ALL views.
# Helper modules provide reusable view logic that's too complex for ERB templates.
# They bridge the gap between models (data) and views (presentation).
#
# PAGY v43+ NOTE:
# Unlike older Pagy versions that required including Pagy::Frontend here for
# view helpers (e.g. pagy_nav), Pagy v43+ puts nav helpers directly on the
# Pagy::Offset instance. Call `@pagy.series_nav` in views — no include needed.
module ApplicationHelper
end
