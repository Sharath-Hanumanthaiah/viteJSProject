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

test('Created event remains retrievable after creation', async ({ page }) => {
  await signInThroughForm(page);
  await openCreateForm(page);
  await fillEvent(page, EVENT);
  await page.getByRole('button', { name: 'Publish Event' }).click();
  await expect(page.getByText('Event created successfully!')).toBeVisible();

  // After creation the backend's event list includes the new event.
  await useMock('GET /api/events', 'with_created');
  await page.reload();

  const card = eventCard(page, EVENT.title);
  await expect(card).toHaveCount(1);
  await expect(card.getByText(EVENT.description, { exact: true })).toBeVisible();
  await expect(card.getByText(EVENT.location, { exact: true })).toBeVisible();
  await expect(card.getByText(`${EVENT.startDate} to ${EVENT.endDate}`, { exact: true })).toBeVisible();
  console.log('CODEVALID_TEST_ASSERTION_OK:api_67427678_2');
});
