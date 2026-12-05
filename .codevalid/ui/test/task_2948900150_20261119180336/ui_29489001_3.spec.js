import { test, expect } from '../../helpers/codevalid-test.js';

test('Event dropdown offers the active events', async ({ page }) => {
  // Given: signed in, on the dashboard
  await page.goto('/signin');
  await page.getByRole('textbox', { name: 'john@example.com' }).fill('john@example.com');
  await page.getByRole('textbox', { name: '••••••••' }).fill('password123');
  await page.getByRole('button', { name: 'Sign In' }).click();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();

  // When / Then: the event dropdown lists the events from GET /api/events
  const eventSelect = page.getByRole('combobox');
  await expect(eventSelect).toBeVisible();
  await expect(eventSelect.locator('option')).toHaveText(['Spring Hackathon 2026', 'AI Summit 2027']);

  // Each option can be selected
  await eventSelect.selectOption({ label: 'AI Summit 2027' });
  await expect(eventSelect).toHaveValue('event_seed002');
  await eventSelect.selectOption({ label: 'Spring Hackathon 2026' });
  await expect(eventSelect).toHaveValue('event_seed001');
  console.log('CODEVALID_TEST_ASSERTION_OK:ui_29489001_3');
});
