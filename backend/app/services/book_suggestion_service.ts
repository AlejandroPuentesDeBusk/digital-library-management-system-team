import { inject } from '@adonisjs/core'
import Book from '#models/book'
import BookSuggestion from '#models/book_suggestion'
import LibraryException from '#exceptions/library_exception'
import OpenLibraryService from '#services/open_library_service'
import type { ExternalBook } from '#services/open_library_service'

/** Open Library result plus what our library knows about it. */
export type SearchResult = ExternalBook & {
  /** Local book id when the library already owns this work, otherwise null. */
  bookId: number | null
  availableCopies: number | null
  /** True when the signed-in user already asked the library to add it. */
  suggestedByMe: boolean
}

/** Pending suggestions for one work, as the administrator sees them. */
export type PendingSuggestion = {
  key: string
  title: string
  author: string
  coverUrl: string | null
  requests: number
  requestedBy: string[]
  lastRequestedAt: string | null
}

@inject()
export default class BookSuggestionService {
  constructor(protected openLibrary: OpenLibraryService) {}

  /** A student asks the library to add a work it does not own yet. */
  async suggest(userId: number, key: string): Promise<BookSuggestion> {
    const owned = await Book.findBy('externalKey', key)
    if (owned) {
      throw LibraryException.conflict('This book is already in the library')
    }

    const previous = await BookSuggestion.query()
      .where('user_id', userId)
      .where('external_key', key)
      .first()
    if (previous) {
      throw LibraryException.conflict('You already suggested this book')
    }

    // Title, author and cover come from Open Library, never from the client.
    const external = await this.openLibrary.findByKey(key)
    if (!external) {
      throw LibraryException.notFound('External book not found')
    }

    try {
      return await BookSuggestion.create({
        userId,
        externalKey: external.key,
        title: external.title,
        author: external.author,
        coverUrl: external.coverUrl,
        status: 'pending',
      })
    } catch (error) {
      if ((error as { code?: string }).code === 'ER_DUP_ENTRY') {
        throw LibraryException.conflict('You already suggested this book')
      }
      throw error
    }
  }

  /** Pending suggestions grouped by work, most requested first. */
  async listPending(): Promise<PendingSuggestion[]> {
    const rows = await BookSuggestion.query()
      .where('status', 'pending')
      .preload('user')
      .orderBy('created_at', 'asc')

    const groups = new Map<string, PendingSuggestion>()
    for (const row of rows) {
      const group = groups.get(row.externalKey) ?? {
        key: row.externalKey,
        title: row.title,
        author: row.author,
        coverUrl: row.coverUrl,
        requests: 0,
        requestedBy: [],
        lastRequestedAt: null,
      }
      group.requests += 1
      group.requestedBy.push(row.user.fullName || row.user.email)
      group.lastRequestedAt = row.createdAt.toISO()
      groups.set(row.externalKey, group)
    }

    return [...groups.values()].sort((a, b) => b.requests - a.requests)
  }

  /** Closes every pending suggestion for a work without importing it. */
  async dismiss(key: string): Promise<void> {
    const pending = await BookSuggestion.query()
      .where('external_key', key)
      .where('status', 'pending')
      .select('id')
    if (pending.length === 0) {
      throw LibraryException.notFound('Suggestion not found')
    }

    await BookSuggestion.query()
      .where('external_key', key)
      .where('status', 'pending')
      .update({ status: 'dismissed' })
  }

  /** Marks the Open Library results the library already owns or the user already suggested. */
  async annotate(results: ExternalBook[], userId: number): Promise<SearchResult[]> {
    const keys = results.map((result) => result.key)
    if (keys.length === 0) {
      return []
    }

    const [books, suggestions] = await Promise.all([
      Book.query()
        .whereIn('external_key', keys)
        .withCount('loans', (loans) => loans.where('status', 'approved').as('approvedLoans')),
      BookSuggestion.query().where('user_id', userId).whereIn('external_key', keys),
    ])

    const booksByKey = new Map(books.map((book) => [book.externalKey, book]))
    const suggestedKeys = new Set(suggestions.map((suggestion) => suggestion.externalKey))

    return results.map((result) => {
      const book = booksByKey.get(result.key)
      const approved = Number(book?.$extras.approvedLoans ?? 0)
      return {
        ...result,
        bookId: book?.id ?? null,
        availableCopies: book ? Math.max(book.copies - approved, 0) : null,
        suggestedByMe: suggestedKeys.has(result.key),
      }
    })
  }
}
