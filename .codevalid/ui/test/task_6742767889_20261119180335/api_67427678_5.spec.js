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

test('Events Setup is reachable from the navigation bar', async ({ page }) => {
  await signInThroughForm(page);
  const link = page.getByRole('navigation').getByRole('link', { name: 'Events Setup' });
  await expect(link).toBeVisible();
  await link.click();
  await expect(page).toHaveURL(/\/events$/);
  await expect(page.getByRole('heading', { name: 'Events Management Setup' })).toBeVisible();
  console.log('CODEVALID_TEST_ASSERTION_OK:api_67427678_5');
});
