# Acronyms many apps declare. The app's inflections also apply to the engine's
# autoloaded constants and to the controllers its routes resolve to.
ActiveSupport::Inflector.inflections(:en) do |inflect|
  inflect.acronym "API"
  inflect.acronym "JSON"
end
