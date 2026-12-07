# AI Guardrails

A concurrency-safe Swift framework for preflight and postflight checks around AI text features.

## Overview

AIGuardrails provides a local, dependency-free safety layer with:

- configurable content categories and case-insensitive word-boundary matching;
- jailbreak phrase and input-prefix controls;
- email, phone, and Luhn-validated payment-card redaction;
- input and output length enforcement;
- actor-isolated per-instance rate limiting;
- structured, codable findings with stable UTF-16 ranges.

Create one AIGuardrails instance for each independent rate-limit scope. Call preflight before text is sent to a model and postflight before model output is displayed or persisted.

A successful check returns SafetyCheckResult. Blocking findings throw SafetyError, whose issues property contains all content findings detected in that pass. Privacy findings are non-blocking when redaction is enabled and are returned with the transformed output.

## Security boundary

This framework is an application-side first line of defense. Keyword and regular-expression rules cannot understand intent or context and must not be represented as comprehensive moderation. Production systems should combine it with authorization, least-privilege data access, provider safety controls, contextual moderation where appropriate, audit logging that does not retain raw sensitive values, and human escalation for high-impact decisions.

## Configuration

AIGuardrailsConfiguration controls dictionaries, redaction rules, size limits, allowlisted prefixes, denylisted phrases, and rate limits. Invalid non-positive limits fail immediately during configuration so unsafe values do not reach runtime traffic.

Default rules are deliberately conservative examples. Product owners should establish and test policy-specific rules with legal, trust-and-safety, privacy, and security reviewers before release.

## Topics

### Core types

- AIGuardrails
- AIGuardrailsConfiguration
- SafetyCheckResult
- SafetyError
- SafetyIssue
- AISafetyCategory

### Privacy

- PIIRedactionRule
- SafetyTextRange
