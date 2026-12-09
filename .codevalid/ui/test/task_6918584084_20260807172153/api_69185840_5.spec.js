import { test, expect } from '../../helpers/codevalid-test.js';

test('Sign in with missing or malformed input is refused', async ({ page }) => {
  await page.goto('/signin');
  const email = page.getByRole('textbox', { name: 'john@example.com' });
  const password = page.getByRole('textbox', { name: '••••••••' });
  const submit = page.getByRole('button', { name: 'Sign In' });

  // Empty email and empty password
  await submit.click();
  await expect(page.getByText('Email is required')).toBeVisible();
  await expect(page.getByText('Password is required')).toBeVisible();
  await expect(page).toHaveURL(/\/signin$/);

  // Malformed email
  await email.fill('not-an-email');
  await password.fill('password123');
  await submit.click();
  await expect(page.getByText('Invalid email address')).toBeVisible();
  await expect(page).toHaveURL(/\/signin$/);

  // Valid email, empty password
  await email.fill('john@example.com');
  await password.fill('');
  await submit.click();
  await expect(page.getByText('Password is required')).toBeVisible();
  await expect(page).toHaveURL(/\/signin$/);
  await expect(page.getByRole('heading', { name: 'Welcome Back' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Sign Out' })).toHaveCount(0);
  console.log('CODEVALID_TEST_ASSERTION_OK:api_69185840_5');
});
