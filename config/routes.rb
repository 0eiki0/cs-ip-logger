# frozen_string_literal: true

CsIpLogger::Engine.routes.draw do
  get "/overlaps" => "admin#overlaps"
  get "/search" => "admin#search"
  get "/users/:user_id" => "admin#user"
end

Discourse::Application.routes.draw do
  mount ::CsIpLogger::Engine, at: "/cs-ip-logger", constraints: StaffConstraint.new
end
