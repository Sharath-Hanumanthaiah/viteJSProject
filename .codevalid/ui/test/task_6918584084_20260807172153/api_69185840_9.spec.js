import { test, expect, useMock } from '../../helpers/codevalid-test.js';

test('Wrong password or unknown account cannot sign in', async ({ page }) => {
  // Given: the backend refuses both credential pairs (401 branch of POST /api/auth/signin)
  await useMock('POST /api/auth/signin', 'invalid_credentials');
  await page.goto('/signin');
  const email = page.getByRole('textbox', { name: 'john@example.com' });
  const password = page.getByRole('textbox', { name: '••••••••' });
  const submit = page.getByRole('button', { name: 'Sign In' });

  // Registered email, wrong password
  await email.fill('john@example.com');
  await password.fill('wrong-password-999');
  await submit.click();
  await expect(page.getByText('Invalid email or password.')).toBeVisible();
  await expect(page).toHaveURL(/\/signin$/);

  // Email with no account
  await email.fill(`nobody${Date.now()}@example.com`);
  await expect(page.getByText('Invalid email or password.')).toHaveCount(0);
  await password.fill('password123');
  await submit.click();
  await expect(page.getByText('Invalid email or password.')).toBeVisible();
  await expect(page).toHaveURL(/\/signin$/);

  // Protected page stays unreachable
  await page.goto('/');
  await expect(page).toHaveURL(/\/signin$/);
  await expect(page.getByRole('heading', { name: 'Welcome Back' })).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toHaveCount(0);
  console.log('CODEVALID_TEST_ASSERTION_OK:api_69185840_9');
});
