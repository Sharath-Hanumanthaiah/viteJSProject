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

test('Event missing a required field is not created', async ({ page }) => {
  await signInThroughForm(page);
  await openCreateForm(page);
  const cards = page.getByRole('heading', { level: 3 });
  await expect(cards).toHaveCount(2);

  await fillEvent(page, { ...EVENT, location: undefined });
  await page.getByRole('button', { name: 'Publish Event' }).click();

  const locationField = page.getByRole('textbox', { name: 'e.g. Auditorium A or Virtual' }).locator('..');
  await expect(locationField.getByText('Location is required')).toBeVisible();
  await expect(page.getByText('Event created successfully!')).toHaveCount(0);
  await expect(page.getByRole('heading', { name: EVENT.title, level: 3 })).toHaveCount(0);
  await expect(cards).toHaveCount(2);
  console.log('CODEVALID_TEST_ASSERTION_OK:api_67427678_3');
});
