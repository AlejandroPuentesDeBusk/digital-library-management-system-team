import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import BookSuggestionService from '#services/book_suggestion_service'
import OpenLibraryService from '#services/open_library_service'
import { searchBooksValidator } from '#validators/book'

@inject()
export default class ExternalBooksController {
  constructor(
    protected openLibrary: OpenLibraryService,
    protected suggestions: BookSuggestionService
  ) {}

  /**
   * GET /api/external-books/search?q=the hobbit
   * Each result also says whether the library owns it and whether the
   * signed-in user already suggested it.
   */
  async search({ auth, request }: HttpContext) {
    const { q } = await request.validateUsing(searchBooksValidator)
    const results = await this.openLibrary.search(q)
    return this.suggestions.annotate(results, auth.getUserOrFail().id)
  }
}
