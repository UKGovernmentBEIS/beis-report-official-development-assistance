RSpec.feature "Users can view the site navigation" do
  context "when the user is not signed in" do
    before do
      logout
    end

    it "does not show the navigation" do
      activity = create(:project_activity)

      visit organisation_path(activity.organisation)

      expect(page).not_to have_css ".govuk-service-navigation__list"
      expect(page).not_to have_link organisation_path(activity.organisation)
    end
  end

  context "when the user is signed in as a partner organisation user" do
    let(:user) { create(:partner_organisation_user) }
    before { authenticate!(user: user) }
    after { logout }

    it "shows the appropriate navigation" do
      visit organisation_path(user.organisation)

      expect(page).to have_css ".govuk-service-navigation__list"
      expect(page).to have_link t("page_title.home"), href: home_path
      expect(page).to have_link t("page_title.report.index"), href: reports_path
      expect(page).to have_link t("page_title.organisation.index"), href: organisations_path, class: "govuk-service-navigation__link"
      expect(page).not_to have_link t("page_title.users.index"), href: users_path
    end
  end

  context "when the user is signed in as a BEIS user" do
    let(:user) { create(:beis_user) }
    before { authenticate!(user: user) }
    after { logout }

    it "shows the appropriate navigation" do
      visit organisation_path(user.organisation)

      expect(page).to have_css ".govuk-service-navigation__list"
      expect(page).to have_link t("page_title.home"), href: home_path
      expect(page).to have_link t("page_title.report.index"), href: reports_path
      expect(page).to have_link t("page_title.organisation.index"), href: organisations_path
      expect(page).to have_link t("page_title.users.index"), href: users_path
    end
  end
end
