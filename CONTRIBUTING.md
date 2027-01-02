# Contributing to Sandbox

Sandbox is maintained by volunteers. Please read these guidelines before requesting an app or opening a pull request.

## What belongs in Sandbox

Sandbox is not a catch-all for self-hosted software; given the large number of existing apps, we are selective about new submissions. A good candidate:

- fits Saltbox's purpose of media acquisition, collection, delivery, and server administration;
- meets a genuine need among Saltbox users, which you can gauge by opening an issue or a poll in our Discord server;
- comes from an established, actively maintained project with solid documentation and broad community adoption.

These points are a guide rather than a checklist. Acceptance is at the reviewers' discretion.

### Debrid services

We do not provide official integrations or support for applications designed primarily around debrid services. We will also decline applications that actively accommodate debrid workflows.

## Role standards

Roles must follow Saltbox conventions. The [role authoring guide](AGENTS.md) documents many of them, but conventions evolve and no written list is complete. Where it does not answer a question, follow current, actively deployed roles and check how your role interacts with the rest of the Saltbox ecosystem. Examples of components to consider, among others:

- [Saltbox](https://github.com/saltyorg/Saltbox): the shared tasks, lookups, and modules that your role's tasks and defaults call;
- [sb](https://github.com/saltyorg/sb-rust): the role tags in `sandbox.yml` and the entries in `announcements.yml`;
- [SDC](https://github.com/saltyorg/sdc): your role's `depends_on` settings.

## Testing

New roles and significant role changes must be deployed with `sb` on a live Saltbox host before they will be considered. Passing CI is not a substitute.

A change is significant if it affects what is deployed or how it runs, such as a change to the Docker image or tag, volumes, ports, environment variables, tasks, or migrations. Changes limited to documentation, comments, or simple refactoring are not significant.

## Announcements

`sb update` shows new entries from `announcements.yml`. Include one in your pull request if your change affects existing installations in a way users need to know about, for example when:

- a variable that users can set is renamed or removed;
- data moves, or must be migrated manually or with a migration tag;
- an image change or major version upgrade changes behavior or configuration;
- a role is removed or reinstated.

Explain what changed, who is affected, and what they need to do, including any commands to run and what happens to existing data. Where the documentation covers this, you can link to the relevant section instead of or in addition to explaining it. Follow the format of the existing entries, and limit the announcement to affected users where possible.

Add new entries at the end of the file. Never edit, reorder, or remove a published entry; post a follow-up instead.

## AI-assisted contributions

AI assistance is tolerated, but you are responsible for everything you submit. You should understand your changes, ensure they follow our conventions and are thoroughly tested.

We will not get drawn into reviewing by way of your coding agent, whether it replies itself or you pass messages back and forth for it. When identifying problematic agentic code that CI does not report, we will simply mark the pull request "Changes requested" until we are satisfied with the changes.

Wholesale AI-generated submissions are time-consuming to assess and are likely to be left waiting.

## Pull requests

- Complete the pull request template, including what you tested and the result.
- Keep each pull request to one application or one cohesive change. Companion roles needed to deploy an application belong in the same pull request; separate applications and unrelated changes do not.
- Make sure CI passes. We may not review a failing pull request unless the failure is clearly unrelated to your changes, such as a transient failure that also occurs on `master`.
