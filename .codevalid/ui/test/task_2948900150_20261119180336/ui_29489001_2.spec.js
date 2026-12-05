import { test, expect } from '../../helpers/codevalid-test.js';

test('Signed-in user sees active events and registrations on the dashboard', async ({ page }) => {
  // When: the user signs in through the sign-in form
  await page.goto('/signin');
  await page.getByRole('textbox', { name: 'john@example.com' }).fill('john@example.com');
  await page.getByRole('textbox', { name: '••••••••' }).fill('password123');
  await page.getByRole('button', { name: 'Sign In' }).click();

  // Then: the dashboard shows the events and the registrations list
  await expect(page).toHaveURL(/\/$/);
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();
  const eventSelect = page.getByRole('combobox');
  await expect(eventSelect).toBeVisible();
  await expect(eventSelect).toContainText('Spring Hackathon 2026');
  await expect(eventSelect).toHaveValue('event_seed001');
  await expect(page.getByRole('heading', { name: /Registered Audience/ })).toContainText('2 Total');
  await expect(page.getByRole('cell', { name: 'Alice Smith' })).toBeVisible();
  await expect(page.getByRole('cell', { name: 'Bob Jones' })).toBeVisible();
  console.log('CODEVALID_TEST_ASSERTION_OK:ui_29489001_2');
});
