# frozen_string_literal: true

CsIpLogger::Engine.routes.draw do
  get "/overlaps" => "admin#overlaps"
  get "/search" => "admin#search"
  get "/users/:user_id" => "admin#user"
  post "/reviews" => "admin#review"
  delete "/reviews" => "admin#unreview"
  get "/pairs" => "admin#pairs"
  post "/pairs" => "admin#create_pair"
  delete "/pairs/:id" => "admin#destroy_pair"
end

Discourse::Application.routes.draw do
  mount ::CsIpLogger::Engine, at: "/cs-ip-logger", constraints: StaffConstraint.new
end
