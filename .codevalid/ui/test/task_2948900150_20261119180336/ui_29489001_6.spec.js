import { test, expect, useMock } from '../../helpers/codevalid-test.js';

test('Registration for an event that has not started yet is blocked', async ({ page }) => {
  test.setTimeout(60000);
  await useMock('POST /api/events', 'future_event');
  await useMock('POST /api/registrations', 'not_open');

  // Given: signed in
  await page.goto('/signin');
  await page.getByRole('textbox', { name: 'john@example.com' }).fill('john@example.com');
  await page.getByRole('textbox', { name: '••••••••' }).fill('password123');
  await page.getByRole('button', { name: 'Sign In' }).click();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();

  // When: an event with future dates is created on Events Setup
  await page.getByRole('link', { name: 'Events Setup' }).first().click();
  await page.getByRole('button', { name: 'Create New Event' }).click();
  await page.getByRole('textbox', { name: 'e.g. Spring Hackathon 2026' }).fill('Future Conf 2030');
  await page.getByRole('textbox', { name: 'e.g. Auditorium A or Virtual' }).fill('Hall C');
  await page.locator('input[name="startDate"]').fill('2030-06-01');
  await page.locator('input[name="endDate"]').fill('2030-06-05');
  await page.getByRole('button', { name: 'Publish Event' }).click();
  await expect(page.getByText('Event created successfully!')).toBeVisible();

  // And the dashboard is opened (the events list now includes the future event)
  await useMock('GET /api/events', 'with_future_event');
  await page.getByRole('link', { name: 'Registrations' }).first().click();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();
  const audience = page.getByRole('heading', { name: /Registered Audience/ });

  // And the future event is selected in the dropdown
  const eventSelect = page.getByRole('combobox');
  await eventSelect.selectOption({ label: 'Future Conf 2030' });
  await expect(eventSelect).toHaveValue('event_future001');
  await expect(audience).toContainText('2 Total');

  // Then: submitting is refused on screen and the list gains no entry
  await expect(page.getByText('Registration Upcoming', { exact: true })).toBeVisible();
  await expect(page.getByText('Registration opens on 2030-06-01.')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Confirm Registration' })).toBeDisabled();
  await expect(page.getByRole('textbox', { name: 'Jane Smith' })).toBeDisabled();
  await expect(audience).toContainText('2 Total');
  console.log('CODEVALID_TEST_ASSERTION_OK:ui_29489001_6');
});
