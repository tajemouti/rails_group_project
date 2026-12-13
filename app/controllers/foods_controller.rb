class FoodsController < ApplicationController
  before_action :set_food, only: %i[update destroy]

  def index
    scope = current_user.foods.search_by_name(params[:q])
    scope = scope.in_stock_only if params[:stock] == 'in'
    scope = scope.out_of_stock_only if params[:stock] == 'out'
    @foods = scope.alphabetical
    @food = current_user.foods.new(measurement_unit: 'g', quantity: 1, price: 5)
    load_pantry_stats
  end

  def new
    @food = current_user.foods.new(measurement_unit: 'g', quantity: 1, price: 5)
  end

  def create
    @food = current_user.foods.new(food_params)

    if @food.save
      load_pantry_stats
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to foods_path, notice: t('flash.food_created') }
      end
    else
      @foods = current_user.foods.alphabetical
      render :new, status: :unprocessable_entity
    end
  end

  def update
    authorize! :update, @food
    if @food.update(food_params)
      load_pantry_stats
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to foods_path, notice: t('flash.food_updated') }
      end
    else
      redirect_to foods_path, alert: @food.errors.full_messages.to_sentence
    end
  end

  def destroy
    authorize! :destroy, @food
    @food.destroy!
    load_pantry_stats

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to foods_path, notice: t('flash.food_deleted'), status: :see_other }
    end
  end

  def bulk_destroy
    ids = Array(params[:food_ids]).map(&:to_i).uniq.reject(&:zero?)
    foods = current_user.foods.where(id: ids)
    deleted_count = 0

    ActiveRecord::Base.transaction do
      deleted_count = foods.size
      foods.destroy_all
    end

    redirect_to foods_path, notice: t('flash.foods_bulk_deleted', count: deleted_count), status: :see_other
  end

  def restock
    count = restock_items_into_pantry(Array(params[:items]))
    message = t('flash.pantry_restocked', count: count)

    respond_to do |format|
      format.json { render json: { count: count, message: message }, status: :ok }
      format.html { redirect_to foods_path, notice: message }
    end
  end

  private

  def restock_items_into_pantry(raw_items)
    restocked = 0
    ActiveRecord::Base.transaction do
      raw_items.each do |raw|
        item = raw.respond_to?(:to_unsafe_h) ? raw.to_unsafe_h : raw.to_h
        name = item['name'].to_s.strip
        qty = item['quantity'].to_i
        next if name.blank? || qty <= 0

        upsert_restocked_food!(name, qty, item)
        restocked += 1
      end
    end
    restocked
  end

  def upsert_restocked_food!(name, qty, item)
    existing = current_user.foods.find_by('LOWER(food) = ?', name.downcase)
    if existing
      existing.update!(quantity: existing.quantity.to_i + qty)
    else
      unit = item['measurement_unit'].to_s.strip.presence || 'pcs'
      price = [item['unit_price'].to_i, 0].max
      translations = item['translations'].is_a?(Hash) ? item['translations'] : {}
      current_user.foods.create!(
        food: name, measurement_unit: unit, price: price, quantity: qty, translations: translations
      )
    end
  end

  def load_pantry_stats
    @in_stock_count = current_user.foods.where('quantity > 0').count
    @low_stock_count = current_user.foods.where('quantity <= 0').count
  end

  def set_food
    @food = Food.find(params[:id])
  end

  def food_params
    params.require(:food).permit(:food, :measurement_unit, :price, :quantity)
  end
end
