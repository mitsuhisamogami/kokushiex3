require 'rails_helper'

RSpec.describe 'トップページからの過去問演習', type: :system do
  before { driven_by(:rack_test) }

  it '会員登録せずにゲストとして試験選択画面に進む' do
    visit root_path

    expect do
      click_button '登録不要で過去問を解く'
    end.to change(User.guest_users, :count).by(1)

    expect(page).to have_current_path(tests_select_path)
    expect(page).to have_button('ゲストログアウト')
  end

  it 'ゲストログイン後は同じアカウントで試験選択画面に進む' do
    visit root_path
    click_button '登録不要で過去問を解く'
    visit root_path

    expect do
      click_link '過去問演習を始める'
    end.not_to change(User.guest_users, :count)

    expect(page).to have_current_path(tests_select_path)
    expect(page).to have_button('ゲストログアウト')
  end
end
