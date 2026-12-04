import LibraryException from '#exceptions/library_exception'

export type ExternalBook = {
  key: string
  title: string
  author: string
  coverUrl: string | null
}

type SearchDocument = {
  key?: string
  title?: string
  author_name?: string[]
  cover_i?: number
}

type SearchResponse = { docs?: SearchDocument[] }

const SEARCH_URL = 'https://openlibrary.org/search.json'
const COVER_URL = 'https://covers.openlibrary.org/b/id'
const WORK_KEY_PATTERN = /^\/works\/OL\d+W$/
const USER_AGENT = 'DigitalLibrary-UTD/1.0 (educational project)'

const RESULT_LIMIT = 15
const REQUEST_TIMEOUT_MS = 8_000
const CACHE_TTL_MS = 5 * 60_000
const MAX_CACHE_ENTRIES = 100
const MIN_REQUEST_GAP_MS = 1_100
const MAX_QUEUE_WAIT_MS = 5_000
const MAX_TEXT_LENGTH = 255

/**
 * Reads bibliographic metadata from the public Open Library API.
 * It caches each query for five minutes and spaces requests about one
 * second apart to keep the load on the public service low.
 */
export default class OpenLibraryService {
  private static cache = new Map<string, { expiresAt: number; books: ExternalBook[] }>()
  private static nextRequestAt = 0

  /** Used by the tests to start every case from a clean state. */
  static reset() {
    OpenLibraryService.cache.clear()
    OpenLibraryService.nextRequestAt = 0
  }

  async search(query: string): Promise<ExternalBook[]> {
    const cacheKey = query.trim().toLowerCase()
    const cached = OpenLibraryService.cache.get(cacheKey)
    if (cached && cached.expiresAt > Date.now()) {
      return cached.books
    }

    await this.waitForTurn()

    const url = new URL(SEARCH_URL)
    url.search = new URLSearchParams({
      q: query,
      limit: String(RESULT_LIMIT),
      fields: 'key,title,author_name,cover_i',
    }).toString()

    let body: SearchResponse
    try {
      const response = await fetch(url, {
        signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
        headers: { 'Accept': 'application/json', 'User-Agent': USER_AGENT },
      })
      if (!response.ok) {
        throw new Error(`Open Library answered ${response.status}`)
      }
      body = (await response.json()) as SearchResponse
    } catch {
      throw LibraryException.providerUnavailable()
    }

    const books = (body.docs ?? [])
      .filter((doc) => doc.key && doc.title && WORK_KEY_PATTERN.test(doc.key))
      .map((doc) => this.toExternalBook(doc))

    if (OpenLibraryService.cache.size >= MAX_CACHE_ENTRIES) {
      OpenLibraryService.cache.clear()
    }
    OpenLibraryService.cache.set(cacheKey, { expiresAt: Date.now() + CACHE_TTL_MS, books })

    return books
  }

  /** Finds one work by its key, for example "/works/OL27482W". */
  async findByKey(key: string): Promise<ExternalBook | undefined> {
    const books = await this.search(`key:${key}`)
    return books.find((book) => book.key === key)
  }

  private toExternalBook(doc: SearchDocument): ExternalBook {
    const author = doc.author_name?.join(', ') || 'Unknown author'

    return {
      key: doc.key!,
      title: doc.title!.slice(0, MAX_TEXT_LENGTH),
      author: author.slice(0, MAX_TEXT_LENGTH),
      coverUrl: doc.cover_i ? `${COVER_URL}/${doc.cover_i}-M.jpg` : null,
    }
  }

  /** Keeps at least MIN_REQUEST_GAP_MS between calls; refuses waits that are too long. */
  private async waitForTurn() {
    const now = Date.now()
    const startAt = Math.max(now, OpenLibraryService.nextRequestAt)

    if (startAt - now > MAX_QUEUE_WAIT_MS) {
      throw LibraryException.providerUnavailable()
    }

    OpenLibraryService.nextRequestAt = startAt + MIN_REQUEST_GAP_MS
    await new Promise((resolve) => setTimeout(resolve, startAt - now))
  }
}
