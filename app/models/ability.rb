class Ability
  include CanCan::Ability

  def initialize(user)
    can :read, Recipe, public: true, user: { demo_sandbox: false }

    return unless user.present?

    if user.super_admin?
      can :manage, :all
      return
    end

    can :manage, Food, user_id: user.id
    can :manage, Recipe, user_id: user.id
    can :manage, RecipeFood, recipe: { user_id: user.id }
    can :manage, MealPlanEntry, user_id: user.id
    can :manage, Inventory, user_id: user.id
    can :manage, InventoryFood, inventory: { user_id: user.id }
    can :manage, RecipeLike, user_id: user.id
    can :manage, RecipeBookmark, user_id: user.id
    can :manage, ChefFollow, follower_id: user.id
    can :create, RecipeComment
    can :destroy, RecipeComment, user_id: user.id
  end
end
