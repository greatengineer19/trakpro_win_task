class SearchesController < ApplicationController
  def index
  end

  def create
    @query = params[:query].to_s.strip
    @search_id = SecureRandom.uuid

    if @query.blank?
      render turbo_stream: turbo_stream.replace(
        "search_workspace",
        partial: "searches/empty_state",
        locals: { message: "Enter a search query to start." }
      ), status: :unprocessable_content
      return
    end

    SearchRequest.create!(id: @search_id, query: @query)
    DispatchSearchJob.perform_later(search_id: @search_id, query: @query)

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to root_path }
    end
  end
end
