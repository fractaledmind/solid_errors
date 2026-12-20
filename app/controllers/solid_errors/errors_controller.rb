module SolidErrors
  class ErrorsController < ApplicationController
    around_action :use_english_when_available

    before_action :set_error, only: %i[show update destroy]

    helper_method :error_scope, :search_query

    # GET /errors
    def index
      errors_table = Error.arel_table
      occurrences_table = Occurrence.arel_table
      query_scope = error_scope.resolved? ? Error.resolved : Error.unresolved
      query_scope = query_scope.search(search_query) if search_query
      query_scope = query_scope.joins(:occurrences)
      @page = Page.new(query_scope.distinct, params)
      @errors = query_scope
        .select(errors_table[Arel.star],
          occurrences_table[:created_at].maximum.as("recent_occurrence"),
          occurrences_table[:id].count.as("occurrences_count"))
        .group(errors_table[:id])
        .order(recent_occurrence: :desc, id: :desc)
        .offset(@page.offset).limit(@page.items)
    end

    # GET /errors/1
    def show
      @page = Page.new(@error.occurrences, params)
      @occurrences = @error.occurrences.offset(@page.offset).limit(@page.items).order(created_at: :desc)
    end

    # PATCH/PUT /errors/1
    def update
      if !@error.update(error_params)
        redirect_to error_path(@error), alert: @error.errors.full_messages.to_sentence
      elsif error_params.key?(:message)
        redirect_to error_path(@error), notice: "Error renamed."
      else
        redirect_to errors_path, notice: "Error marked as resolved."
      end
    end

    # DELETE /errors/1
    def destroy
      if @error.resolved?
        @error.destroy
        redirect_to errors_path(scope: :resolved), notice: "Error deleted."
      else
        redirect_to error_path(@error), alert: "You must resolve the error before deleting it."
      end
    end

    private

    # Only allow a list of trusted parameters through.
    def error_params
      params.require(:error).permit(:resolved_at, :message)
    end

    def set_error
      @error = Error.find(params[:id])
    end

    # The dashboard's strings ship in English only; apps that don't allow :en keep their own locale
    def use_english_when_available(&action)
      return action.call unless I18n.locale_available?(:en)

      I18n.with_locale(:en, &action)
    end

    def error_scope
      ActiveSupport::StringInquirer.new(params[:scope] || "unresolved")
    end

    def search_query
      params[:q].to_s.strip.presence
    end
  end
end
