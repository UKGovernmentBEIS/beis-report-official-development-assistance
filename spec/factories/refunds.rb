FactoryBot.define do
  factory :refund do
    transaction_type { "1" }
    disbursement_channel { "1" }
    currency { "gbp" }
    ingested { false }
    financial_quarter { FinancialQuarter.for_date(Date.current).quarter }
    financial_year { FinancialQuarter.for_date(Date.current).financial_year.start_year }
    value { BigDecimal("110.01") }

    association :parent_activity, factory: :project_activity
    association :report

    receiving_organisation_name { nil }
    receiving_organisation_reference { nil }
    receiving_organisation_type { nil }

    after(:create) do |refund, _evaluator|
      create(:comment, commentable: refund, report: refund.report)
      refund.reload
    end
  end
end
