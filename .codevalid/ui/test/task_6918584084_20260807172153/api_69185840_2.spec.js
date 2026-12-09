import { test, expect } from '../../helpers/codevalid-test.js';

test('Newly created account can sign in with its credentials', async ({ page }) => {
  test.setTimeout(60000);
  const id = `ui2${Date.now()}${Math.floor(Math.random() * 1000)}`;
  const email = `${id}@example.com`;
  const password = 'secret123';

  // Given: an account created through Sign Up
  await page.goto('/signup');
  await page.getByRole('textbox', { name: 'johndoe' }).fill(id);
  await page.getByRole('textbox', { name: 'John Doe' }).fill('Returning Signin User');
  await page.getByRole('textbox', { name: 'john@example.com' }).fill(email);
  await page.getByRole('textbox', { name: '••••••••' }).fill(password);
  await page.getByRole('button', { name: 'Create Account' }).click();
  await expect(page.getByRole('heading', { name: 'Registration Desk', level: 1 })).toBeVisible();

  // and the session is ended
  await page.getByRole('button', { name: 'Sign Out' }).click();
  await expect(page).toHaveURL(/\/signin$/);

  // When: signing in with the same credentials
  await page.getByRole('textbox', { name: 'john@example.com' }).fill(email);
  await page.getByRole('textbox', { name: '••••••••' }).fill(password);
  await page.getByRole('button', { name: 'Sign In' }).click();

  // Then
  await expect(page).toHaveURL(/\/$/);
  await expect(page.getByRole('heading', { name: 'Registration Desk', level: 1 })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Sign Out' })).toBeVisible();
  console.log('CODEVALID_TEST_ASSERTION_OK:api_69185840_2');
});
