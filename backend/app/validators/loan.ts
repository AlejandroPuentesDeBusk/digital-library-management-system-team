import vine from '@vinejs/vine'

export const requestLoanValidator = vine.compile(
  vine.object({
    bookId: vine.number().withoutDecimals().min(1),
  })
)
