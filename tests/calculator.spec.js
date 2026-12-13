
const { test, expect } = require('@playwright/test');

const additionCases = [
    { a: '5', b: '3', expected: '8' },
    { a: '10', b: '20', expected: '30' },
    { a: '0', b: '5', expected: '5' },
    { a: '5', b: '0', expected: '5' },
    { a: '2.5', b: '3.5', expected: '6' },
    { a: '999', b: '1', expected: '1000' }
];

async function clickNumber(page, number) {
    for (const digit of number) {
        await page.getByRole('button', {
            name: digit,
            exact: true
        }).click();
    }
}

for (const { a, b, expected } of additionCases) {
    test(`Addition: ${a} + ${b} = ${expected}`, async ({ page }) => {
        await page.goto('file://' + process.cwd() + '/index.html');

        await clickNumber(page, a);
        await page.getByRole('button', { name: '+', exact: true }).click();
        await clickNumber(page, b);
        await page.getByRole('button', { name: '=', exact: true }).click();

        await expect(page.locator('#display')).toHaveValue(expected);
    });
}


test('Subtraction: 9 - 4 = 5', async ({ page }) => {
    await page.goto('file://' + process.cwd() + '/index.html');

    await clickNumber(page, '9');
    await page.getByRole('button', { name: '-', exact: true }).click();
    await clickNumber(page, '4');
    await page.getByRole('button', { name: '=', exact: true }).click();

    await expect(page.locator('#display')).toHaveValue('5');
});
