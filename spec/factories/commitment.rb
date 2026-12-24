FactoryBot.define do
  factory :commitment do
    association :activity, factory: :programme_activity
    value { BigDecimal("120.45") }
    transaction_date { Date.current }
  end
end
