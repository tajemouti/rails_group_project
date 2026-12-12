class FoodsController < ApplicationController
  before_action :set_food, only: %i[update destroy]

  def index
    @foods = current_user.foods.search_by_name(params[:q]).alphabetical
    @food = current_user.foods.new(measurement_unit: 'g', quantity: 1, price: 2)
    load_pantry_stats
  end

  def new
    @food = current_user.foods.new(measurement_unit: 'g', quantity: 1, price: 2)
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

  private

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
