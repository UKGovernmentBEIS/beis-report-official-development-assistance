RSpec.describe Budget::Export do
  let(:fund) { Fund.by_short_name("NF") }
  let(:activity_stub) { double("ActiveRecord::Relation") }

  let(:activities) { build_list(:project_activity, 5, budgets: budgets) }
  let(:budgets) do
    [
      build(:budget, financial_year: 2018, value: 100, created_at: Time.current),
      build(:budget, financial_year: 2019, value: 80, created_at: Time.current),
      build(:budget, financial_year: 2020, value: 75, created_at: Time.current),
      build(:budget, financial_year: 2021, value: 20, created_at: Time.current)
    ]
  end

  context "when an organisation is not specified" do
    subject { described_class.new(source_fund: fund) }

    before(with_activities: true) do
      allow(Activity).to receive(:includes).with(:budgets, :extending_organisation).and_return(activity_stub)
      allow(activity_stub).to receive(:not_fund).and_return(activity_stub)
      allow(activity_stub).to receive(:where).with(source_fund_code: fund.id).and_return(activities)
    end

    describe "#filename" do
      it "returns the filename" do
        expect(subject.filename).to eq("NF_budgets.csv")
      end
    end

    describe "#headers" do
      context "when there are no activities" do
        it "returns just the headers" do
          expect(subject.headers).to eq(Budget::Export::HEADERS)
        end
      end

      context "when there are activities present", :with_activities do
        it "returns the headers and the relevant financial years" do
          expect(subject.headers).to eq(Budget::Export::HEADERS + [
            "2018-2019",
            "2019-2020",
            "2020-2021",
            "2021-2022"
          ])
        end

        context "when there are no budgets present" do
          let(:activities) { build_list(:project_activity, 5) }

          it "returns just the headers" do
            expect(subject.headers).to eq(Budget::Export::HEADERS)
          end
        end
      end
    end

    describe "#rows" do
      context "when there are no activities" do
        it "returns an empty array" do
          expect(subject.rows).to eq([])
        end
      end

      context "when there are activities present", :with_activities do
        let(:activity1) { build(:project_activity, budgets: activity_1_budgets) }
        let(:activity2) { build(:project_activity, budgets: activity_2_budgets) }
        let(:activities) { [activity1, activity2] }

        let(:activity_1_budgets) do
          [
            build(:budget, financial_year: 2018, value: 100, created_at: Time.current),
            build(:budget, financial_year: 2018, value: -20, created_at: Time.current),
            build(:budget, financial_year: 2019, value: 80, created_at: Time.current),
            build(:budget, financial_year: 2021, value: 20, created_at: Time.current)
          ]
        end

        let(:activity_2_budgets) do
          [
            build(:budget, financial_year: 2018, value: 100, created_at: Time.current),
            build(:budget, financial_year: 2019, value: 80, created_at: Time.current),
            build(:budget, financial_year: 2020, value: 75, created_at: Time.current),
            build(:budget, financial_year: 2020, value: 25, created_at: Time.current),
            build(:budget, financial_year: 2021, value: 20, created_at: Time.current)
          ]
        end

        context "when an activity has several budgets for the same financial year" do
          let(:activities) { [activity1] }
          let(:activity_1_budgets) do
            [
              build(:budget, financial_year: 2021, value: 60, created_at: 1.day.ago),
              build(:budget, financial_year: 2021, value: 20, created_at: 2.days.ago)
            ]
          end

          it "lists them in the order they were created" do
            expect(subject.rows.map(&:last)).to eq(["20.00", "60.00"])
          end
        end

        it "returns the budgets for the activities" do
          expect(subject.rows).to match_array([
            [
              activity1.roda_identifier,
              activity1.partner_organisation_identifier,
              activity1.extending_organisation.name,
              "Project (level C)",
              activity1.title,
              "",
              "100.00",
              "80.00",
              "0.00",
              "20.00"
            ],
            [
              activity1.roda_identifier,
              activity1.partner_organisation_identifier,
              activity1.extending_organisation.name,
              "Project (level C)",
              activity1.title,
              "",
              "-20.00",
              "0.00",
              "0.00",
              "0.00"
            ],
            [
              activity2.roda_identifier,
              activity2.partner_organisation_identifier,
              activity2.extending_organisation.name,
              "Project (level C)",
              activity2.title,
              "",
              "100.00",
              "80.00",
              "75.00",
              "20.00"
            ],
            [
              activity2.roda_identifier,
              activity2.partner_organisation_identifier,
              activity2.extending_organisation.name,
              "Project (level C)",
              activity2.title,
              "",
              "0.00",
              "0.00",
              "25.00",
              "0.00"
            ]
          ])
        end

        context "when there's a Level B activity with a budget and comments" do
          let(:programme_activity) { build(:programme_activity, budgets: programme_activity_budgets) }
          let(:programme_activity_budgets) { [build(:budget, financial_year: 2018, value: 1000)] }
          let!(:programme_activity_comment_1) { create(:comment, commentable: programme_activity, owner: build(:beis_user), body: "Budgets, budgets, budgets") }
          let!(:programme_activity_comment_2) { create(:comment, commentable: programme_activity, owner: build(:beis_user), body: "Excellent budgeting") }

          let(:activities) { [programme_activity] }

          it "returns the budget and pipe-separated comments for the activity" do
            expect(subject.rows).to match_array([
              [
                programme_activity.roda_identifier,
                programme_activity.partner_organisation_identifier,
                programme_activity.extending_organisation.name,
                "Programme (level B)",
                programme_activity.title,
                "Budgets, budgets, budgets|Excellent budgeting",
                "1000.00"
              ]
            ])
          end
        end

        context "when there are no budgets present" do
          let(:activities) { build_list(:project_activity, 5) }

          it "returns an empty array" do
            expect(subject.rows).to eq([])
          end
        end
      end
    end
  end

  context "when an organisation is specified" do
    let(:organisation) { build(:partner_organisation) }

    subject { described_class.new(source_fund: fund, organisation: organisation) }

    describe "#filename" do
      it "returns the filename" do
        expect(subject.filename).to eq("NF_#{organisation.beis_organisation_reference}_budgets.csv")
      end
    end

    describe "#rows" do
      it "only fetches activities for the specified organisation" do
        expect(Activity).to receive(:where).with(extending_organisation: organisation).and_return(activity_stub)
        expect(activity_stub).to receive(:includes).with(:budgets, :extending_organisation).and_return(activity_stub)
        expect(activity_stub).to receive(:not_fund).and_return(activity_stub)
        expect(activity_stub).to receive(:where).with(source_fund_code: fund.id).and_return(activities)

        subject.rows
      end
    end
  end
end
