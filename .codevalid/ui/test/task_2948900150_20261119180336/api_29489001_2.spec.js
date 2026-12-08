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

test('Authenticated user sees active events and registrations', async ({ page }) => {
  test.setTimeout(60000);
  // Given: signed-in user; an active event with one existing registration
  await useMock('GET /api/events', 'registration_desk');
  await useMock('GET /api/registrations/:eventId', 'active_existing');
  await signInThroughForm(page);

  // When: open the dashboard
  await page.goto('/');
  await expect(page.getByRole('heading', { name: 'Registration Desk' })).toBeVisible();

  // Then: events load into the selector ...
  const selector = page.getByRole('combobox');
  await expect(selector).toBeVisible();
  for (const title of ['CV Ended Event', 'CV Ends Today Event', 'CV Active Event', 'CV Starts Today Event', 'CV Not Started Event']) {
    await expect(selector).toContainText(title);
  }
  // ... and the registrations of the selected event are listed
  await selector.selectOption({ label: 'CV Active Event' });
  await expect(selector).toHaveValue('event_cv_active');
  const row = audienceRow(page, 'dana.attendee@example.com');
  await expect(row).toHaveCount(1);
  await expect(row).toContainText('Dana Attendee');
  await expect(row).toContainText('555-0100');
  await expect(page.getByText('1 Total')).toBeVisible();
  console.log('CODEVALID_TEST_ASSERTION_OK:api_29489001_2');
});
