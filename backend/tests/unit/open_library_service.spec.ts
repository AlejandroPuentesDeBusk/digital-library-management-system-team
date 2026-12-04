import { test } from '@japa/runner'
import OpenLibraryService from '#services/open_library_service'

const originalFetch = globalThis.fetch

test.group('OpenLibraryService', (group) => {
  group.each.setup(() => {
    OpenLibraryService.reset()
    return () => {
      globalThis.fetch = originalFetch
    }
  })

  test('transforms a search response into local book metadata', async ({ assert }) => {
    globalThis.fetch = async () =>
      new Response(
        JSON.stringify({
          docs: [
            { key: '/works/OL123W', title: 'Test book', author_name: ['Author'], cover_i: 42 },
          ],
        }),
        { status: 200 }
      )

    const books = await new OpenLibraryService().search('mock book')

    assert.equal(books[0].title, 'Test book')
    assert.equal(books[0].coverUrl, 'https://covers.openlibrary.org/b/id/42-M.jpg')
  })

  test('uses "Unknown author" and no cover when the data is missing', async ({ assert }) => {
    globalThis.fetch = async () =>
      new Response(JSON.stringify({ docs: [{ key: '/works/OL9W', title: 'Untitled draft' }] }), {
        status: 200,
      })

    const [book] = await new OpenLibraryService().search('draft')

    assert.equal(book.author, 'Unknown author')
    assert.isNull(book.coverUrl)
  })

  test('serves a repeated query from the cache', async ({ assert }) => {
    let calls = 0
    globalThis.fetch = async () => {
      calls += 1
      return new Response(JSON.stringify({ docs: [] }), { status: 200 })
    }

    const service = new OpenLibraryService()
    await service.search('Dune')
    await service.search('dune ')

    assert.equal(calls, 1)
  })
})
