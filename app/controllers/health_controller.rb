class HealthController < ActionController::API
  before_action :set_cors_headers

  def show
    render json: { status: 'ok', app: 'recipe-atelier' }, status: :ok
  end

  def preflight
    head :ok
  end

  private

  def set_cors_headers
    response.headers['Access-Control-Allow-Origin'] = '*'
    response.headers['Access-Control-Allow-Methods'] = 'GET, OPTIONS'
    response.headers['Access-Control-Allow-Headers'] = 'Origin, Content-Type, Accept'
  end
end
