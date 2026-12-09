import { test, expect } from '../../helpers/codevalid-test.js';

test('New user signs up and reaches the dashboard', async ({ page }) => {
  const id = `ui1${Date.now()}${Math.floor(Math.random() * 1000)}`;

  await page.goto('/signup');
  await page.getByRole('textbox', { name: 'johndoe' }).fill(id);
  await page.getByRole('textbox', { name: 'John Doe' }).fill('Signup Dashboard User');
  await page.getByRole('textbox', { name: 'john@example.com' }).fill(`${id}@example.com`);
  await page.getByRole('textbox', { name: '••••••••' }).fill('secret123');
  await page.getByRole('button', { name: 'Create Account' }).click();

  await expect(page).toHaveURL(/\/$/);
  await expect(page.getByRole('heading', { name: 'Registration Desk', level: 1 })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Sign Out' })).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Welcome Back' })).toHaveCount(0);
  console.log('CODEVALID_TEST_ASSERTION_OK:api_69185840_1');
});
