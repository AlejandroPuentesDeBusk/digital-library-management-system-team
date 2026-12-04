import { inject } from '@adonisjs/core'
import db from '@adonisjs/lucid/services/db'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import Book from '#models/book'
import BookSuggestion from '#models/book_suggestion'
import Loan, { ACTIVE_LOAN_STATUSES } from '#models/loan'
import LibraryException from '#exceptions/library_exception'
import OpenLibraryService from '#services/open_library_service'

export type BookWithAvailability = ReturnType<Book['serialize']> & {
  availableCopies: number
}

type BookChanges = Partial<Pick<Book, 'title' | 'author' | 'copies'>>

const MAX_ROWS = 200

@inject()
export default class BookService {
  constructor(protected openLibrary: OpenLibraryService) {}

  /** Catalog ordered by title, with the copies still free to lend. */
  async list(): Promise<BookWithAvailability[]> {
    const books = await this.queryWithApprovedCount().orderBy('title').limit(MAX_ROWS)
    return books.map((book) => this.present(book))
  }

  async find(id: number): Promise<BookWithAvailability> {
    const book = await this.queryWithApprovedCount().where('id', id).first()
    if (!book) {
      throw LibraryException.notFound('Book not found')
    }
    return this.present(book)
  }

  async create(data: Pick<Book, 'title' | 'author' | 'copies'>): Promise<BookWithAvailability> {
    const book = await Book.create(data)
    return { ...book.serialize(), availableCopies: book.copies }
  }

  /** Copies can never drop below the number of books currently lent. */
  async update(id: number, changes: BookChanges): Promise<BookWithAvailability> {
    await db.transaction(async (trx) => {
      const book = await Book.query({ client: trx }).where('id', id).forUpdate().first()
      if (!book) {
        throw LibraryException.notFound('Book not found')
      }

      if (changes.copies !== undefined) {
        const lent = await this.countApproved(book.id, trx)
        if (changes.copies < lent) {
          throw LibraryException.conflict('Copies below active loans')
        }
      }

      book.merge(changes)
      book.useTransaction(trx)
      await book.save()
    })

    return this.find(id)
  }

  /**
   * Removes a book from the catalog. A book with pending or approved loans
   * cannot be deleted; its finished loans (returned or rejected) are removed
   * with it in the same transaction.
   */
  async delete(id: number): Promise<void> {
    await db.transaction(async (trx) => {
      const book = await Book.query({ client: trx }).where('id', id).forUpdate().first()
      if (!book) {
        throw LibraryException.notFound('Book not found')
      }

      const activeLoans = await Loan.query({ client: trx })
        .where('book_id', id)
        .whereIn('status', ACTIVE_LOAN_STATUSES)
        .forUpdate()
        .select('id')
      if (activeLoans.length > 0) {
        throw LibraryException.conflict('Cannot delete a book with pending or active loans')
      }

      await Loan.query({ client: trx }).where('book_id', id).delete()
      book.useTransaction(trx)
      await book.delete()
    })
  }

  /** Copies a work from Open Library into the local catalog. */
  async importFromOpenLibrary(key: string, copies: number): Promise<BookWithAvailability> {
    const existing = await Book.findBy('externalKey', key)
    if (existing) {
      throw LibraryException.conflict('Book already imported')
    }

    const external = await this.openLibrary.findByKey(key)
    if (!external) {
      throw LibraryException.notFound('External book not found')
    }

    try {
      const book = await Book.create({
        title: external.title,
        author: external.author,
        externalKey: external.key,
        coverUrl: external.coverUrl,
        copies,
      })
      // Students who asked for this work see it as part of the library now.
      await BookSuggestion.query()
        .where('external_key', external.key)
        .where('status', 'pending')
        .update({ status: 'imported' })
      return { ...book.serialize(), availableCopies: book.copies }
    } catch (error) {
      // Two admins importing the same work at once: the UNIQUE index decides.
      if ((error as { code?: string }).code === 'ER_DUP_ENTRY') {
        throw LibraryException.conflict('Book already imported')
      }
      throw error
    }
  }

  /** Books with the number of copies currently lent ("approved" loans). */
  private queryWithApprovedCount() {
    return Book.query().withCount('loans', (loans) =>
      loans.where('status', 'approved').as('approvedLoans')
    )
  }

  private present(book: Book): BookWithAvailability {
    const approved = Number(book.$extras.approvedLoans ?? 0)
    return { ...book.serialize(), availableCopies: Math.max(book.copies - approved, 0) }
  }

  private async countApproved(bookId: number, trx: TransactionClientContract) {
    const rows = await Loan.query({ client: trx })
      .where('book_id', bookId)
      .where('status', 'approved')
      .forUpdate()
      .select('id')
    return rows.length
  }
}
