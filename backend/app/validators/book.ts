import vine from '@vinejs/vine'

const OPEN_LIBRARY_WORK_KEY = /^\/works\/OL\d+W$/
const MAX_COPIES = 1000

export const createBookValidator = vine.compile(
  vine.object({
    title: vine.string().trim().minLength(1).maxLength(255),
    author: vine.string().trim().minLength(1).maxLength(255),
    copies: vine.number().withoutDecimals().min(1).max(MAX_COPIES),
  })
)

export const updateBookValidator = vine.compile(
  vine.object({
    title: vine.string().trim().minLength(1).maxLength(255).optional(),
    author: vine.string().trim().minLength(1).maxLength(255).optional(),
    copies: vine.number().withoutDecimals().min(0).max(MAX_COPIES).optional(),
  })
)

export const importBookValidator = vine.compile(
  vine.object({
    key: vine.string().trim().regex(OPEN_LIBRARY_WORK_KEY),
    copies: vine.number().withoutDecimals().min(1).max(MAX_COPIES),
  })
)

export const searchBooksValidator = vine.compile(
  vine.object({
    q: vine.string().trim().minLength(2).maxLength(100),
  })
)
