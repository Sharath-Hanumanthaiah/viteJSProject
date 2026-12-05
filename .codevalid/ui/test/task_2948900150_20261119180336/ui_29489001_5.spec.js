import { test, expect, useMock } from '../../helpers/codevalid-test.js';

test('Registration for an event that has already ended is blocked', async ({ page }) => {
  test.setTimeout(60000);
  await useMock('POST /api/events', 'past_event');
  await useMock('POST /api/registrations', 'closed');

  // Given: signed in
  await page.goto('/signin');
  await page.getByRole('textbox', { name: 'john@example.com' }).fill('john@example.com');
  await page.getByRole('textbox', { name: '••••••••' }).fill('password123');
  await page.getByRole('button', { name: 'Sign In' }).click();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();

  // When: an event with past dates is created on Events Setup
  await page.getByRole('link', { name: 'Events Setup' }).first().click();
  await page.getByRole('button', { name: 'Create New Event' }).click();
  await page.getByRole('textbox', { name: 'e.g. Spring Hackathon 2026' }).fill('Retro Dev Meetup 2020');
  await page.getByRole('textbox', { name: 'e.g. Auditorium A or Virtual' }).fill('Hall B');
  await page.locator('input[name="startDate"]').fill('2020-03-01');
  await page.locator('input[name="endDate"]').fill('2020-03-03');
  await page.getByRole('button', { name: 'Publish Event' }).click();
  await expect(page.getByText('Event created successfully!')).toBeVisible();

  // And the dashboard is opened (the events list now includes the past event)
  await useMock('GET /api/events', 'with_past_event');
  await page.getByRole('link', { name: 'Registrations' }).first().click();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();
  const audience = page.getByRole('heading', { name: /Registered Audience/ });

  // And the past event is selected in the dropdown
  const eventSelect = page.getByRole('combobox');
  await eventSelect.selectOption({ label: 'Retro Dev Meetup 2020' });
  await expect(eventSelect).toHaveValue('event_past001');
  await expect(audience).toContainText('2 Total');

  // Then: submitting is refused on screen and the list gains no entry
  await expect(page.getByText('Registration Closed', { exact: true })).toBeVisible();
  await expect(page.getByText('Registration closed on 2020-03-03.')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Confirm Registration' })).toBeDisabled();
  await expect(page.getByRole('textbox', { name: 'Jane Smith' })).toBeDisabled();
  await expect(audience).toContainText('2 Total');
  console.log('CODEVALID_TEST_ASSERTION_OK:ui_29489001_5');
});
