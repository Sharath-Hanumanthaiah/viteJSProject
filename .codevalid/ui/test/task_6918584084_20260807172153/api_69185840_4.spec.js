import { test, expect } from '../../helpers/codevalid-test.js';

test('Existing user signs in with credentials', async ({ page }) => {
  await page.goto('/signin');
  await page.getByRole('textbox', { name: 'john@example.com' }).fill('john@example.com');
  await page.getByRole('textbox', { name: '••••••••' }).fill('password123');
  await page.getByRole('button', { name: 'Sign In' }).click();

  await expect(page).toHaveURL(/\/$/);
  await expect(page.getByRole('heading', { name: 'Registration Desk', level: 1 })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Sign Out' })).toBeVisible();
  console.log('CODEVALID_TEST_ASSERTION_OK:api_69185840_4');
});
