import { test, expect, useMock } from '../../helpers/codevalid-test.js';

async function signInThroughForm(page) {
  await page.goto('/signin');
  await page.getByRole('textbox', { name: 'john@example.com' }).fill('john@example.com');
  await page.getByRole('textbox', { name: '••••••••' }).fill('password123');
  await page.getByRole('button', { name: 'Sign In' }).click();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();
}

async function openCreateForm(page) {
  await page.goto('/events');
  await expect(page.getByRole('heading', { name: 'Events Management Setup' })).toBeVisible();
  await page.getByRole('button', { name: 'Create New Event' }).click();
  await expect(page.getByRole('heading', { name: 'New Event Setup' })).toBeVisible();
}

async function fillEvent(page, { title, description, location, startDate, endDate }) {
  const form = page.locator('form');
  if (title !== undefined) await page.getByRole('textbox', { name: 'e.g. Spring Hackathon 2026' }).fill(title);
  if (description !== undefined) await page.getByRole('textbox', { name: 'Summarize event activities...' }).fill(description);
  if (location !== undefined) await page.getByRole('textbox', { name: 'e.g. Auditorium A or Virtual' }).fill(location);
  if (startDate !== undefined) await form.locator('input[name="startDate"]').fill(startDate);
  if (endDate !== undefined) await form.locator('input[name="endDate"]').fill(endDate);
}

// Matches the POST /api/events default fixture (the event the backend answers with).
const EVENT = {
  title: 'New Test Event',
  description: 'A test event created via the form.',
  location: 'Test Venue',
  startDate: '2026-12-01',
  endDate: '2026-12-15',
};

function eventCard(page, title) {
  return page.locator('main div.glass').filter({ has: page.getByRole('heading', { name: title, level: 3 }) });
}

test('Registration refused outside the event window', async ({ page }) => {
  await useMock('GET /api/events', 'outside_window');
  await useMock('GET /api/registrations/:eventId', 'empty');
  await signInThroughForm(page);

  const select = page.getByRole('combobox');
  const submit = page.getByRole('button', { name: 'Confirm Registration' });

  // Upcoming event
  await select.selectOption({ label: 'CV Future Event' });
  await expect(page.getByText('Registration Upcoming', { exact: true })).toBeVisible();
  await expect(page.getByRole('textbox', { name: 'Jane Smith' })).toBeDisabled();
  await expect(submit).toBeDisabled();
  await expect(page.getByText('No Registered Attendees')).toBeVisible();
  await expect(page.getByText('Attendee registered successfully!')).toHaveCount(0);

  // Closed event
  await select.selectOption({ label: 'CV Past Event' });
  await expect(page.getByText('Registration Closed', { exact: true })).toBeVisible();
  await expect(page.getByRole('textbox', { name: 'Jane Smith' })).toBeDisabled();
  await expect(submit).toBeDisabled();
  await expect(page.getByText('No Registered Attendees')).toBeVisible();
  await expect(page.getByText('Attendee registered successfully!')).toHaveCount(0);
  console.log('CODEVALID_TEST_ASSERTION_OK:api_67427678_8');
});
