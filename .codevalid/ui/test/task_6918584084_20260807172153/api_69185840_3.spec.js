import { test, expect } from '../../helpers/codevalid-test.js';

test('Sign up with missing or invalid input is refused', async ({ page }) => {
  await page.goto('/signup');
  // Username and full name left empty; malformed email; password under 6 characters
  await page.getByRole('textbox', { name: 'john@example.com' }).fill('user@example');
  await page.getByRole('textbox', { name: '••••••••' }).fill('123');
  await page.getByRole('button', { name: 'Create Account' }).click();

  await expect(page.getByText('Username is required')).toBeVisible();
  await expect(page.getByText('Full name is required')).toBeVisible();
  await expect(page.getByText('Invalid email address')).toBeVisible();
  await expect(page.getByText('Password must be at least 6 characters')).toBeVisible();
  await expect(page).toHaveURL(/\/signup$/);
  await expect(page.getByRole('heading', { name: 'Create an Account' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Sign Out' })).toHaveCount(0);
  console.log('CODEVALID_TEST_ASSERTION_OK:api_69185840_3');
});
