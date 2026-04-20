import Component from "@glimmer/component";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { htmlSafe } from "@ember/template";
import RequestGroupMembershipForm from "discourse/components/modal/request-group-membership-form";
import dIcon from "discourse/helpers/d-icon";
import { ajax } from "discourse/lib/ajax";
import { apiInitializer } from "discourse/lib/api";

class ExtraCategoryCard extends Component {
  @service modal;

  get logoUrl() {
    const { logo_url, icon } = this.args.category;
    if (logo_url) {
      return logo_url;
    }
    if (icon?.startsWith("http") || icon?.startsWith("//")) {
      return icon;
    }
    return null;
  }

  get cardStyle() {
    const color = this.args.category.color || "aaaaaa";
    return htmlSafe(`--category-color: #${color};`);
  }

  @action
  requestToJoin(groupName) {
    this.modal.show(RequestGroupMembershipForm, {
      model: {
        group: {
          name: groupName,
          membership_request_template: null,
          requestMembership(reason) {
            return ajax(`/groups/${groupName}/request_membership.json`, {
              type: "POST",
              data: { reason },
            });
          },
        },
      },
    });
  }

  <template>
    <div class="extra-category-card-wrapper">
      <div class="category-card extra-category-card" style={{this.cardStyle}}>
        <div class="category-card-header">
          {{#if this.logoUrl}}
            <div class="category-logo">
              <img src={{this.logoUrl}} alt={{@category.name}} />
            </div>
          {{else}}
            <div class="category-logo extra-category-icon">
              {{dIcon @category.icon}}
            </div>
          {{/if}}
          <h3 class="category-card-title">{{@category.name}}</h3>
        </div>
        <div class="category-card-content">
          {{#if @category.description}}
            <p class="category-card-description">{{@category.description}}</p>
          {{/if}}
        </div>
        {{#if @category.group}}
          <div class="extra-category-footer">
            <button
              class="btn btn-primary request-membership-btn"
              type="button"
              {{on "click" (fn this.requestToJoin @category.group)}}
            >
              Request to Join
            </button>
          </div>
        {{/if}}
      </div>
    </div>
  </template>
}

class ExtraCategoriesList extends Component {
  @service currentUser;

  get visibleCategories() {
    const allCategories = settings.extra_categories ?? [];

    if (this.currentUser?.admin) {
      return [];
    }

    const userGroupNames = new Set(
      this.currentUser?.groups?.map((g) => g.name) ?? []
    );

    return allCategories.filter(
      (cat) => !cat.group || !userGroupNames.has(cat.group)
    );
  }

  <template>
    {{#if this.visibleCategories.length}}
      <section class="category-grid extra-categories-grid">
        {{#each this.visibleCategories as |category|}}
          <ExtraCategoryCard @category={{category}} />
        {{/each}}
      </section>
    {{/if}}
  </template>
}

export default apiInitializer((api) => {
  if (!settings.extra_categories?.length) {
    return;
  }

  api.renderInOutlet("below-discovery-categories", ExtraCategoriesList);
});
