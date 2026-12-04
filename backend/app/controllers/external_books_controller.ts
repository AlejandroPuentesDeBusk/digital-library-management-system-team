import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import OpenLibraryService from '#services/open_library_service'
import { searchBooksValidator } from '#validators/book'

@inject()
export default class ExternalBooksController {
  constructor(protected openLibrary: OpenLibraryService) {}

  /** GET /api/external-books/search?q=the hobbit */
  async search({ request }: HttpContext) {
    const { q } = await request.validateUsing(searchBooksValidator)
    return this.openLibrary.search(q)
  }
}
