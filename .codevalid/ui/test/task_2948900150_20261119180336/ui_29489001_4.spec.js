import { test, expect } from '../../helpers/codevalid-test.js';

test('Register an attendee for an event whose dates include today', async ({ page }) => {
  test.setTimeout(60000);
  // Given: signed in, on the dashboard
  await page.goto('/signin');
  await page.getByRole('textbox', { name: 'john@example.com' }).fill('john@example.com');
  await page.getByRole('textbox', { name: '••••••••' }).fill('password123');
  await page.getByRole('button', { name: 'Sign In' }).click();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();

  // When: the user selects the event running today (2026-11-01 to 2026-12-31) and registers an attendee
  const eventSelect = page.getByRole('combobox');
  await eventSelect.selectOption({ label: 'Spring Hackathon 2026' });
  await expect(page.getByText('Registration Active')).toBeVisible();
  const audience = page.getByRole('heading', { name: /Registered Audience/ });
  await expect(audience).toContainText('2 Total');

  await page.getByRole('textbox', { name: 'Jane Smith' }).fill('Carol White');
  await page.getByRole('textbox', { name: 'jane@smith.com' }).fill('carol@example.com');
  await page.getByRole('textbox', { name: '+1 (555) 000-0000' }).fill('+1 (555) 111-0003');
  await page.getByRole('button', { name: 'Confirm Registration' }).click();

  // Then: accepted, and the new entry appears in the registrations list
  await expect(page.getByText('Attendee registered successfully!')).toBeVisible();
  await expect(audience).toContainText('3 Total');
  const newRow = page.getByRole('row').filter({ hasText: 'Carol White' });
  await expect(newRow).toBeVisible();
  await expect(newRow).toContainText('carol@example.com');
  console.log('CODEVALID_TEST_ASSERTION_OK:ui_29489001_4');
});
