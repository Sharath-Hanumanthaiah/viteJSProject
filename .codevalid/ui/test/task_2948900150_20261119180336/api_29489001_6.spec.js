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

test("Registration accepted on the event's start or end date", async ({ page }) => {
  test.setTimeout(90000);
  // Given: signed-in user creates an event starting today and one ending today (2026-12-08)
  await useMock('GET /api/events', 'registration_desk');
  await useMock('GET /api/registrations/:eventId', 'empty');
  await signInThroughForm(page);
  await useMock('POST /api/events', 'starts_today');
  await createEvent(page, { title: 'CV Starts Today Event', startDate: '2026-12-08', endDate: '2026-12-11' });
  await useMock('POST /api/events', 'ends_today');
  await createEvent(page, { title: 'CV Ends Today Event', startDate: '2026-12-05', endDate: '2026-12-08' });

  // When / Then: register for the event starting today
  const one = { name: 'Attendee One', email: 'att1@example.com', phone: '555-0101' };
  await useMock('POST /api/registrations', 'starts_today_attendee');
  await openDashboardAndSelect(page, 'CV Starts Today Event');
  await expect(page.getByText('Registration Active', { exact: true })).toBeVisible();
  await fillAttendee(page, one);
  await registerButton(page).click();
  await expect(page.getByText('Attendee registered successfully!')).toBeVisible();
  await expect(audienceRow(page, one.email)).toHaveCount(1);
  await expect(audienceRow(page, one.email)).toContainText(one.name);

  // When / Then: register for the event ending today
  const two = { name: 'Attendee Two', email: 'att2@example.com', phone: '555-0102' };
  await useMock('POST /api/registrations', 'ends_today_attendee');
  await page.getByRole('combobox').selectOption({ label: 'CV Ends Today Event' });
  await expect(page.getByText('Registration Active', { exact: true })).toBeVisible();
  await expect(page.getByText('0 Total')).toBeVisible();
  await fillAttendee(page, two);
  await registerButton(page).click();
  await expect(page.getByText('Attendee registered successfully!')).toBeVisible();
  await expect(audienceRow(page, two.email)).toHaveCount(1);
  await expect(audienceRow(page, two.email)).toContainText(two.name);
  console.log('CODEVALID_TEST_ASSERTION_OK:api_29489001_6');
});
