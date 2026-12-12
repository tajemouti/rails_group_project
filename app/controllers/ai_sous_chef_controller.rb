class AiSousChefController < ApplicationController
  skip_before_action :authenticate_user!

  RECIPE_INTENT_REGEX = /\b(create|generate|make|write)\b.*\brecipe\b|recette\s+(de|pour|d')|وصفة/i

  def create
    return generate_recipe if recipe_generation_intent?

    recipe = find_accessible_recipe(params[:recipe_id])
    return render_empty_prompt_error if empty_unfocused_request?(recipe)

    @guidance = AiSousChefService.new(
      user: current_user,
      recipe: recipe,
      locale: I18n.locale,
      focus: params[:focus]
    ).call

    render_sous_chef_frame('ai_sous_chef/result', { guidance: @guidance }, @guidance)
  end

  def chat
    message = params[:message].to_s.strip
    return render json: { error: t('ai_sous_chef.empty_prompt_error') }, status: :unprocessable_entity if message.blank?

    recipe = find_accessible_recipe(params[:recipe_id])
    result = AiSousChefChatService.new(
      message: message,
      history: parse_history(params[:history]),
      user: current_user,
      recipe: recipe,
      locale: I18n.locale
    ).call

    render json: result, status: :ok
  end

  def generate_recipe
    prompt = params[:focus].presence || params[:prompt].to_s.strip
    return render_empty_prompt_error if prompt.blank?

    variation = params[:variation].to_i
    @recipe_draft = AiRecipeGeneratorService.new(
      prompt: prompt,
      user: current_user,
      locale: I18n.locale,
      avoid_title: params[:avoid_title],
      variation: variation,
      exclude_photo: params[:exclude_photo]
    ).call

    render_sous_chef_frame(
      'ai_sous_chef/recipe_preview',
      { recipe_draft: @recipe_draft, original_prompt: prompt, variation: variation },
      @recipe_draft
    )
  end

  def save_recipe
    owner = resolve_recipe_owner!
    recipe = RecipePersisterService.new(user: owner, params: save_recipe_params).call

    respond_to do |format|
      format.json { render json: { id: recipe.id, redirect_url: recipe_path(recipe) }, status: :created }
      format.html { redirect_to recipe_path(recipe), notice: t('ai_sous_chef.recipe_saved'), status: :see_other }
      format.turbo_stream do
        redirect_to recipe_path(recipe), notice: t('ai_sous_chef.recipe_saved'), status: :see_other
      end
    end
  rescue ActiveRecord::RecordInvalid => e
    respond_to do |format|
      format.json { render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity }
      format.html { redirect_back fallback_location: root_path, alert: e.record.errors.full_messages.to_sentence }
    end
  end

  private

  def recipe_generation_intent?
    params[:mode] == 'recipe' || params[:focus].to_s.match?(RECIPE_INTENT_REGEX)
  end

  def parse_history(raw)
    return raw if raw.is_a?(Array)
    return [] if raw.blank?

    JSON.parse(raw.to_s)
  rescue JSON::ParserError
    []
  end

  def empty_unfocused_request?(recipe)
    params[:focus].to_s.strip.blank? && recipe.blank? && params[:allow_empty] != '1'
  end

  def render_empty_prompt_error
    msg = t('ai_sous_chef.empty_prompt_error')
    error_html = %(<turbo-frame id="ai_sous_chef_result"><p class="text-xs font-semibold text-[#C2410C]">) \
                 "#{ERB::Util.html_escape(msg)}</p></turbo-frame>"
    respond_to do |format|
      format.json { render json: { error: msg }, status: :unprocessable_entity }
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace('ai_sous_chef_result', html: error_html),
               status: :unprocessable_entity
      end
      format.html { render plain: msg, status: :unprocessable_entity }
    end
  end

  def render_sous_chef_frame(partial_path, locals, json_payload)
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          'ai_sous_chef_result',
          partial: partial_path,
          formats: [:html],
          locals: locals
        )
      end
      format.html { render partial: partial_path, locals: locals, layout: false }
      format.json { render json: json_payload }
    end
  end

  def resolve_recipe_owner!
    return current_user if user_signed_in?

    demo_user = DemoAccountSeeder.create_ephemeral_sandbox!
    sign_in(:user, demo_user)
    demo_user
  end

  def find_accessible_recipe(recipe_id)
    return nil if recipe_id.blank?

    recipe = Recipe.find_by(id: recipe_id)
    return nil unless recipe && can?(:read, recipe)

    recipe
  end

  def save_recipe_params
    params.require(:recipe).permit(
      :name, :description, :steps, :cuisine, :difficulty,
      :preparation_time, :cooking_time, :servings, :public, :image_url, :translations_json,
      ingredients: %i[name measurement_unit price quantity translations_json]
    )
  end
end
