import { test, expect } from '../../helpers/codevalid-test.js';

test('Visitor who is not signed in is redirected from protected pages', async ({ page }) => {
  // Given: a fresh browser context with no session
  await page.goto('/events');
  await expect(page).toHaveURL(/\/signin$/);
  await expect(page.getByRole('heading', { name: 'Welcome Back' })).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Events Management Setup' })).toHaveCount(0);

  await page.goto('/');
  await expect(page).toHaveURL(/\/signin$/);
  await expect(page.getByRole('heading', { name: 'Welcome Back' })).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toHaveCount(0);
  await expect(page.getByRole('button', { name: 'Sign Out' })).toHaveCount(0);
  console.log('CODEVALID_TEST_ASSERTION_OK:api_69185840_11');
});
