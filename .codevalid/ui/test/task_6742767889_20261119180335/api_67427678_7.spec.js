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

test('Attendee can be registered while the event window is open', async ({ page }) => {
  await useMock('GET /api/events', 'open_window');
  await signInThroughForm(page);

  await expect(page.getByRole('combobox')).toContainText('Spring Hackathon 2026');
  await expect(page.getByText('Registration Active')).toBeVisible();
  const total = page.getByRole('heading', { name: /Registered Audience/ });
  await expect(total).toContainText('2 Total');

  // Values match the POST /api/registrations default fixture.
  await page.getByRole('textbox', { name: 'Jane Smith' }).fill('Carol White');
  await page.getByRole('textbox', { name: 'jane@smith.com' }).fill('carol@example.com');
  await page.getByRole('textbox', { name: '+1 (555) 000-0000' }).fill('+1 (555) 111-0003');
  await page.getByRole('button', { name: 'Confirm Registration' }).click();

  await expect(page.getByText('Attendee registered successfully!')).toBeVisible();
  const row = page.getByRole('row').filter({ hasText: 'Carol White' });
  await expect(row).toHaveCount(1);
  await expect(row).toContainText('carol@example.com');
  await expect(total).toContainText('3 Total');
  console.log('CODEVALID_TEST_ASSERTION_OK:api_67427678_7');
});
