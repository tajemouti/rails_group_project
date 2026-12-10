class GeneralShoppingListsController < ApplicationController
  def index
    @calculator = ShoppingListCalculator.new(current_user)
    @items = @calculator.items
    @total_items_count = @calculator.total_items_count
    @total_cost = @calculator.total_cost

    respond_to do |format|
      format.html
      format.csv do
        send_data @calculator.to_csv,
                  filename: "recipe-atelier-shopping-list-#{Date.current}.csv",
                  type: 'text/csv; charset=utf-8'
      end
      format.text do
        send_data @calculator.to_txt,
                  filename: "recipe-atelier-shopping-list-#{Date.current}.txt",
                  type: 'text/plain; charset=utf-8'
      end
    end
  end
end
