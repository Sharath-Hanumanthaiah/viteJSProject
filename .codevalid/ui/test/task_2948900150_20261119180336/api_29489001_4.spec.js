import { test, expect, useMock } from '../../helpers/codevalid-test.js';

// The fixtures' event windows are written around this date (UTC); the app compares
// new Date().toISOString().slice(0, 10) against each event's startDate/endDate.
const TODAY = new Date('2026-12-08T12:00:00.000Z');

async function signInThroughForm(page) {
  await page.clock.setFixedTime(TODAY);
  await page.goto('/signin');
  await page.getByRole('textbox', { name: 'john@example.com' }).fill('john@example.com');
  await page.getByRole('textbox', { name: '••••••••' }).fill('password123');
  await page.getByRole('button', { name: 'Sign In' }).click();
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();
}

async function createEvent(page, { title, startDate, endDate }) {
  await page.goto('/events');
  await page.getByRole('button', { name: 'Create New Event' }).click();
  await page.getByRole('textbox', { name: 'e.g. Spring Hackathon 2026' }).fill(title);
  await page.getByRole('textbox', { name: 'Summarize event activities...' }).fill('cv test');
  await page.getByRole('textbox', { name: 'e.g. Auditorium A or Virtual' }).fill('Test Hall');
  await page.locator('form input[name="startDate"]').fill(startDate);
  await page.locator('form input[name="endDate"]').fill(endDate);
  await page.getByRole('button', { name: 'Publish Event' }).click();
  await expect(page.getByText('Event created successfully!')).toBeVisible();
}

async function openDashboardAndSelect(page, title) {
  await page.goto('/');
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();
  await page.getByRole('combobox').selectOption({ label: title });
}

const nameInput = (page) => page.getByRole('textbox', { name: 'Jane Smith' });
const emailInput = (page) => page.getByRole('textbox', { name: 'jane@smith.com' });
const phoneInput = (page) => page.getByRole('textbox', { name: '+1 (555) 000-0000' });
const registerButton = (page) => page.getByRole('button', { name: 'Confirm Registration' });
const audienceRow = (page, text) => page.getByRole('table').getByRole('row').filter({ hasText: text });

async function fillAttendee(page, a) {
  await nameInput(page).fill(a.name);
  await emailInput(page).fill(a.email);
  await phoneInput(page).fill(a.phone);
}

test('Registration blocked for event not yet started', async ({ page }) => {
  test.setTimeout(60000);
  // Given: signed-in user creates an event starting 2026-12-11 (after today, 2026-12-08)
  await useMock('POST /api/events', 'not_started');
  await useMock('GET /api/events', 'registration_desk');
  await useMock('GET /api/registrations/:eventId', 'empty');
  await signInThroughForm(page);
  await createEvent(page, { title: 'CV Not Started Event', startDate: '2026-12-11', endDate: '2026-12-14' });

  // When: on the dashboard, select that event and try to fill the attendee form
  await openDashboardAndSelect(page, 'CV Not Started Event');

  // Then: registration is blocked and no attendee is listed
  await expect(page.getByText('Registration Upcoming', { exact: true })).toBeVisible();
  await expect(page.getByText('Registration opens on 2026-12-11.')).toBeVisible();
  await expect(nameInput(page)).toBeDisabled();
  await expect(emailInput(page)).toBeDisabled();
  await expect(phoneInput(page)).toBeDisabled();
  await expect(registerButton(page)).toBeDisabled();
  await expect(page.getByText('Attendee registered successfully!')).toHaveCount(0);
  await expect(page.getByRole('heading', { name: 'No Registered Attendees' })).toBeVisible();
  await expect(page.getByText('0 Total')).toBeVisible();
  await expect(page.getByRole('table')).toHaveCount(0);
  console.log('CODEVALID_TEST_ASSERTION_OK:api_29489001_4');
});
