// SPDX-License-Identifier: Apache-2.0 OR MIT

export type AttestResult = { status: "not_implemented" };

/**
 * Apple App Attest is not yet implemented.
 * This does not check the device, and it does not block the request.
 */
export function verifyAppAttest(token: string | undefined): AttestResult {
  void token;
  return { status: "not_implemented" };
}
