import { test } from '@japa/runner'
import testUtils from '@adonisjs/core/services/test_utils'
import Book from '#models/book'
import BookSuggestion from '#models/book_suggestion'
import OpenLibraryService from '#services/open_library_service'
import { createUser } from '#tests/helpers'

const originalFetch = globalThis.fetch
const DUNE_KEY = '/works/OL893414W'

/** Makes Open Library answer every request with one work: Dune. */
function mockOpenLibraryWithDune() {
  globalThis.fetch = async () =>
    new Response(
      JSON.stringify({
        docs: [{ key: DUNE_KEY, title: 'Dune', author_name: ['Frank Herbert'], cover_i: 7 }],
      }),
      { status: 200 }
    )
}

test.group('Book suggestions', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())
  group.each.setup(() => {
    OpenLibraryService.reset()
    mockOpenLibraryWithDune()
    return () => {
      globalThis.fetch = originalFetch
    }
  })

  test('a student can ask the library to add a book', async ({ client, assert }) => {
    const student = await createUser('student')

    const response = await client
      .post('/api/book-suggestions')
      .json({ key: DUNE_KEY })
      .loginAs(student)

    response.assertStatus(201)
    response.assertBodyContains({ externalKey: DUNE_KEY, title: 'Dune', status: 'pending' })
    assert.lengthOf(await BookSuggestion.query().where('user_id', student.id), 1)
  })

  test('the same student cannot suggest the same book twice (409)', async ({ client }) => {
    const student = await createUser('student')
    await client.post('/api/book-suggestions').json({ key: DUNE_KEY }).loginAs(student)

    const response = await client
      .post('/api/book-suggestions')
      .json({ key: DUNE_KEY })
      .loginAs(student)

    response.assertStatus(409)
    response.assertBody({ message: 'You already suggested this book' })
  })

  test('a book already in the library cannot be suggested (409)', async ({ client }) => {
    const student = await createUser('student')
    await Book.create({ title: 'Dune', author: 'Frank Herbert', externalKey: DUNE_KEY, copies: 1 })

    const response = await client
      .post('/api/book-suggestions')
      .json({ key: DUNE_KEY })
      .loginAs(student)

    response.assertStatus(409)
    response.assertBody({ message: 'This book is already in the library' })
  })

  test('the administrator sees suggestions grouped by book', async ({ client, assert }) => {
    const admin = await createUser('admin')
    const first = await createUser('student')
    const second = await createUser('student')
    await client.post('/api/book-suggestions').json({ key: DUNE_KEY }).loginAs(first)
    await client.post('/api/book-suggestions').json({ key: DUNE_KEY }).loginAs(second)

    const response = await client.get('/api/book-suggestions').loginAs(admin)

    response.assertStatus(200)
    assert.lengthOf(response.body(), 1)
    assert.equal(response.body()[0].key, DUNE_KEY)
    assert.equal(response.body()[0].requests, 2)
    assert.sameMembers(response.body()[0].requestedBy, [first.fullName, second.fullName])
  })

  test('importing the book closes its suggestions', async ({ client, assert }) => {
    const admin = await createUser('admin')
    const student = await createUser('student')
    await client.post('/api/book-suggestions').json({ key: DUNE_KEY }).loginAs(student)

    const imported = await client
      .post('/api/books/import')
      .json({ key: DUNE_KEY, copies: 2 })
      .loginAs(admin)
    const pending = await client.get('/api/book-suggestions').loginAs(admin)

    imported.assertStatus(201)
    assert.lengthOf(pending.body(), 0)
    const suggestion = await BookSuggestion.findByOrFail('externalKey', DUNE_KEY)
    assert.equal(suggestion.status, 'imported')
  })

  test('the administrator can dismiss a suggestion', async ({ client, assert }) => {
    const admin = await createUser('admin')
    const student = await createUser('student')
    await client.post('/api/book-suggestions').json({ key: DUNE_KEY }).loginAs(student)

    const response = await client.patch('/api/book-suggestions/OL893414W/dismiss').loginAs(admin)
    const pending = await client.get('/api/book-suggestions').loginAs(admin)

    response.assertStatus(204)
    assert.lengthOf(pending.body(), 0)
  })

  test('search results say what the library owns and what I suggested', async ({
    client,
    assert,
  }) => {
    const student = await createUser('student')
    await client.post('/api/book-suggestions').json({ key: DUNE_KEY }).loginAs(student)

    const before = await client.get('/api/external-books/search').qs({ q: 'dune' }).loginAs(student)
    const book = await Book.create({
      title: 'Dune',
      author: 'Frank Herbert',
      externalKey: DUNE_KEY,
      copies: 3,
    })
    OpenLibraryService.reset()
    const after = await client.get('/api/external-books/search').qs({ q: 'dune' }).loginAs(student)

    assert.include(before.body()[0], { bookId: null, suggestedByMe: true })
    assert.include(after.body()[0], { bookId: book.id, availableCopies: 3 })
  })

  test('only students suggest and only administrators review (403)', async ({ client }) => {
    const admin = await createUser('admin')
    const student = await createUser('student')

    const adminSuggests = await client
      .post('/api/book-suggestions')
      .json({ key: DUNE_KEY })
      .loginAs(admin)
    const studentLists = await client.get('/api/book-suggestions').loginAs(student)

    adminSuggests.assertStatus(403)
    studentLists.assertStatus(403)
  })
})
