#include "stack_merge.h"

#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/**
 * Stack slot merging: aggregates (structs, arrays, ...) whose lives do not overlap share one stack slot.
 *
 * lir_stack_alloc gives every aggregate its own slot and a LEA that puts the slot address in a var. Everything else
 * reaches the aggregate through the vars its LEAs define and the vars made from them (its aliases), so the aggregate is
 * alive while one of them is. The pass runs after interval_build, so the intervals of the aliases are known, and before
 * allocate_walk, which puts the spill slots behind the new layout.
 *
 * An aggregate keeps a slot of its own (pinned) when its address may be kept where the pass cannot follow it:
 * - a & or an `as anyptr` took it (linear_stack_pin), the address is good until the function returns, as in C
 * - an alias is stored in memory
 * - the slot is reached without a LEA
 * A call only uses its arguments while it runs: a callee keeping the address of a by-value argument after it returns
 * is the use of a dead value, as in C.
 *
 * NAX_STACK_MERGE=0 turns the pass off, NAX_STACK_MERGE_FUNC=<substring> runs it only on the functions whose name
 * contains the substring, NAX_STACK_MERGE_DEBUG=1 prints the frame of every function before and after it.
 * NAX_STACK_MERGE_POISON=1 (lir_stack_poison) fills an aggregate when it comes to life, a life too short shows up as
 * a wrong value.
 */

typedef struct {
    stack_agg_t *agg;
    char *pinned; // why the aggregate keeps its own slot, NULL when it may share one
    int from;
    int to; // exclusive
    int64_t offset; // the new slot is -offset
} merge_item_t;

typedef struct {
    closure_t *c;
    merge_item_t *items;
    table_t *table; // var ident -> slice_t of merge_item_t*, the aggregates the var may point into
    slice_t *vars; // lir_var_t*, one per ident in table
    bool changed;
} alias_t;

static bool stack_merge_enabled(closure_t *c) {
    char *env = getenv("NAX_STACK_MERGE");
    if (env && str_equal(env, "0")) {
        return false;
    }

    char *func = getenv("NAX_STACK_MERGE_FUNC");
    if (func && func[0] && !strstr(c->linkident, func)) {
        return false;
    }

    return true;
}

static bool stack_merge_debug(void) {
    char *env = getenv("NAX_STACK_MERGE_DEBUG");
    return env && str_equal(env, "1");
}

static void pin(merge_item_t *item, char *reason) {
    if (!item->pinned) {
        item->pinned = reason;
    }
}

static slice_t *alias_items(alias_t *alias, lir_var_t *var) {
    return table_get(alias->table, var->ident);
}

static void alias_add(alias_t *alias, lir_var_t *var, merge_item_t *item) {
    slice_t *items = table_get(alias->table, var->ident);
    if (!items) {
        items = slice_new();
        table_set(alias->table, var->ident, items);
        slice_push(alias->vars, var);
    }

    for (int i = 0; i < items->count; ++i) {
        if (items->take[i] == item) {
            return;
        }
    }

    slice_push(items, item);
    alias->changed = true;

    if (table_exist(alias->c->stack_pins, var->old)) {
        pin(item, "address taken");
    }
}

// the vars whose value the op reads: a var, the vars of a call or a phi, and for a lea the base and index of the
// address it computes. A var that is only the base of a load or a store gives an address the op reads or writes, not
// a value the op passes on.
static void value_vars(lir_operand_t *operand, slice_t *out, bool address) {
    if (!operand) {
        return;
    }

    switch (operand->assert_type) {
        case LIR_OPERAND_VAR:
            slice_push(out, operand->value);
            break;
        case LIR_OPERAND_ARGS: {
            slice_t *args = operand->value;
            for (int i = 0; i < args->count; ++i) {
                lir_operand_t *arg = args->take[i];
                if (arg->assert_type == LIR_OPERAND_VAR) {
                    slice_push(out, arg->value);
                }
            }
            break;
        }
        case LIR_OPERAND_PHI_BODY:
        case LIR_OPERAND_VARS:
        case LIR_OPERAND_PARAMS: {
            slice_t *vars = operand->value;
            for (int i = 0; i < vars->count; ++i) {
                slice_push(out, vars->take[i]);
            }
            break;
        }
        case LIR_OPERAND_INDIRECT_ADDR: {
            if (!address) {
                break;
            }
            lir_indirect_addr_t *addr = operand->value;
            if (addr->base && addr->base->assert_type == LIR_OPERAND_VAR) {
                slice_push(out, addr->base->value);
            }
            if (addr->index && addr->index->assert_type == LIR_OPERAND_VAR) {
                slice_push(out, addr->index->value);
            }
            break;
        }
        default:
            break;
    }
}

static slice_t *op_items(alias_t *alias, slice_t *vars) {
    slice_t *result = slice_new();
    for (int i = 0; i < vars->count; ++i) {
        slice_t *items = alias_items(alias, vars->take[i]);
        if (!items) {
            continue;
        }
        for (int j = 0; j < items->count; ++j) {
            bool exists = false;
            for (int k = 0; k < result->count; ++k) {
                if (result->take[k] == items->take[j]) {
                    exists = true;
                    break;
                }
            }
            if (!exists) {
                slice_push(result, items->take[j]);
            }
        }
    }
    return result;
}

static void pin_all(slice_t *items, char *reason) {
    for (int i = 0; i < items->count; ++i) {
        pin(items->take[i], reason);
    }
}

// one round over the function: the outputs of an op that reads an alias become aliases too
static void alias_round(alias_t *alias) {
    closure_t *c = alias->c;
    for (int b = 0; b < c->blocks->count; ++b) {
        basic_block_t *block = c->blocks->take[b];
        for (linked_node *node = linked_first(block->operations); node->value != NULL; node = node->succ) {
            lir_op_t *op = node->value;

            if (op->code == LIR_OPCODE_LEA && op->first->assert_type == LIR_OPERAND_STACK &&
                op->output->assert_type == LIR_OPERAND_VAR) {
                lir_stack_t *stack = op->first->value;
                if (stack->agg) {
                    alias_add(alias, op->output->value, &alias->items[stack->agg->id]);
                    continue;
                }
            }

            slice_t *inputs = slice_new();
            value_vars(op->first, inputs, op->code == LIR_OPCODE_LEA);
            value_vars(op->second, inputs, false);
            value_vars(op->addend, inputs, false);
            slice_t *items = op_items(alias, inputs);
            if (items->count == 0) {
                continue;
            }

            lir_operand_t *output = op->output;
            if (!output) {
                continue;
            }

            if (output->assert_type == LIR_OPERAND_VAR) {
                for (int i = 0; i < items->count; ++i) {
                    alias_add(alias, output->value, items->take[i]);
                }
            } else if (output->assert_type == LIR_OPERAND_INDIRECT_ADDR || output->assert_type == LIR_OPERAND_STACK ||
                       output->assert_type == LIR_OPERAND_SYMBOL_VAR) {
                pin_all(items, "stored in memory");
            }
        }
    }
}

static void item_touch(merge_item_t *item, int from, int to) {
    if (from < item->from) {
        item->from = from;
    }
    if (to > item->to) {
        item->to = to;
    }
}

// a value moved into a fixed register is passed to the next call, which may read or write the aggregate while it runs
static int next_call_end(basic_block_t *block, linked_node *node) {
    int end = OP(node)->id + 1;
    for (linked_node *n = node->succ; n->value != NULL; n = n->succ) {
        end = OP(n)->id + 1;
        if (OP(n)->code == LIR_OPCODE_CALL || OP(n)->code == LIR_OPCODE_RT_CALL) {
            break;
        }
    }
    return end;
}

static void lives(alias_t *alias) {
    closure_t *c = alias->c;
    for (int b = 0; b < c->blocks->count; ++b) {
        basic_block_t *block = c->blocks->take[b];
        for (linked_node *node = linked_first(block->operations); node->value != NULL; node = node->succ) {
            lir_op_t *op = node->value;

            slice_t *vars = slice_new();
            slice_t *operands = extract_all_operands(op, FLAG(LIR_OPERAND_VAR));
            for (int i = 0; i < operands->count; ++i) {
                slice_push(vars, ((lir_operand_t *) operands->take[i])->value);
            }

            slice_t *items = op_items(alias, vars);
            int to = op->id + 1;
            if (op->output && op->output->assert_type == LIR_OPERAND_REG) {
                to = next_call_end(block, node);
            }
            for (int i = 0; i < items->count; ++i) {
                item_touch(items->take[i], op->id, to);
            }
        }
    }

    // an interval covers the loops a var lives across
    for (int i = 0; i < alias->vars->count; ++i) {
        lir_var_t *var = alias->vars->take[i];
        slice_t *items = alias_items(alias, var);
        interval_t *interval = table_get(c->interval_table, var->ident);
        if (!interval) {
            pin_all(items, "alias without an interval");
            continue;
        }

        if (!interval->first_range) {
            continue;
        }

        for (int j = 0; j < items->count; ++j) {
            item_touch(items->take[j], interval->first_range->from, interval->last_range->to);
        }
    }
}

// the aggregate slots are the only ones in the frame yet, and each is reached through its own lir_stack_t
static bool scan_slots(closure_t *c, merge_item_t *items) {
    for (int b = 0; b < c->blocks->count; ++b) {
        basic_block_t *block = c->blocks->take[b];
        for (linked_node *node = linked_first(block->operations); node->value != NULL; node = node->succ) {
            lir_op_t *op = node->value;
            slice_t *operands = extract_all_operands(op, FLAG(LIR_OPERAND_STACK));
            for (int i = 0; i < operands->count; ++i) {
                lir_operand_t *operand = operands->take[i];
                lir_stack_t *stack = operand->value;
                if (!stack->agg) {
                    if (stack->slot < 0) {
                        return false; // a frame slot of something else, leave the frame as it is
                    }
                    continue;
                }

                if (op->code != LIR_OPCODE_LEA || op->first != operand || op->output->assert_type != LIR_OPERAND_VAR) {
                    pin(&items[stack->agg->id], "slot used directly");
                }
            }
        }
    }

    return true;
}

static int item_compare(const void *a, const void *b) {
    merge_item_t *x = *(merge_item_t **) a;
    merge_item_t *y = *(merge_item_t **) b;
    if (x->from != y->from) {
        return x->from < y->from ? -1 : 1;
    }
    return x->agg->id - y->agg->id;
}

// the aggregates in the order they come to life, each takes a free slot of its size and kind or a new one at the end
static int64_t layout(closure_t *c, merge_item_t *items) {
    int count = c->stack_aggs->count;
    merge_item_t **order = malloc(sizeof(merge_item_t *) * count);
    for (int i = 0; i < count; ++i) {
        order[i] = &items[i];
    }
    qsort(order, count, sizeof(merge_item_t *), item_compare);

    slice_t *active = slice_new();
    slice_t *free_items = slice_new(); // the last occupant of a free slot
    int64_t end = 0;
    for (int i = 0; i < count; ++i) {
        merge_item_t *item = order[i];

        for (int j = 0; j < active->count;) {
            merge_item_t *a = active->take[j];
            if (a->to <= item->from) {
                slice_push(free_items, a);
                slice_remove(active, j);
                continue;
            }
            j++;
        }

        // pointers and plain data never share a slot, a word the gc scans stays a word that held a pointer
        item->offset = 0;
        for (int j = 0; j < free_items->count; ++j) {
            merge_item_t *f = free_items->take[j];
            if (f->agg->size == item->agg->size && f->agg->has_ptr == item->agg->has_ptr) {
                item->offset = f->offset;
                slice_remove(free_items, j);
                break;
            }
        }

        if (item->offset == 0) {
            end += item->agg->size;
            item->offset = end;
        }

        slice_push(active, item);
    }

    free(order);
    return end;
}

void stack_merge(closure_t *c) {
    int count = c->stack_aggs->count;
    // an asm body lays out its own slots, #naked and a body that moves sp are asm too
    if (count < 2 || c->fndef->is_asm || !stack_merge_enabled(c)) {
        return;
    }

    merge_item_t *items = mallocz(sizeof(merge_item_t) * count);
    for (int i = 0; i < count; ++i) {
        items[i].agg = c->stack_aggs->take[i];
        items[i].from = INT_MAX;
        items[i].to = 0;
    }

    if (!scan_slots(c, items)) {
        free(items);
        return;
    }

    alias_t alias = {.c = c, .items = items, .table = table_new(), .vars = slice_new()};
    do {
        alias.changed = false;
        alias_round(&alias);
    } while (alias.changed);

    lives(&alias);

    for (int i = 0; i < count; ++i) {
        merge_item_t *item = &items[i];
        if (item->pinned) {
            item->from = 0;
            item->to = INT_MAX;
        }
    }

    int64_t end = layout(c, items);
    int64_t old_end = c->stack_offset;
    if (stack_merge_debug()) {
        fprintf(stderr, "[stack_merge] %s %ld -> %ld\n", c->linkident, (long) old_end, (long) end);
        for (int i = 0; i < count; ++i) {
            merge_item_t *item = &items[i];
            fprintf(stderr, "[stack_merge]   agg %d size=%ld ptr=%d slot %ld -> %ld live [%d, %d) %s\n", i,
                    (long) item->agg->size, item->agg->has_ptr, (long) item->agg->slot, (long) -item->offset,
                    item->from, item->to, item->pinned ? item->pinned : "");
        }
    }

    if (end >= old_end) {
        free(items);
        return;
    }

    // move every operand in an aggregate along with it, and build the gc bits of the new frame: a word holds a
    // pointer when it does in any of the aggregates that share it
    bitmap_t *gc_bits = bitmap_new(c->stack_gc_bits->size);
    for (int i = 0; i < count; ++i) {
        merge_item_t *item = &items[i];
        stack_agg_t *agg = item->agg;
        for (int j = 0; j < agg->stacks->count; ++j) {
            lir_stack_t *stack = agg->stacks->take[j];
            stack->slot = -item->offset + stack->agg_offset;
        }

        rtype_t rtype = *(rtype_t *) ct_list_value(ct_rtype_list, ct_rtype_index(type_hash(agg->type)));
        uint8_t *malloc_gc_bits = CTDATA(rtype.malloc_gc_bits_offset);
        uint64_t bit_index_end = (item->offset - 1) / POINTER_SIZE;
        uint64_t bit_index_count = agg->type.storage_size / POINTER_SIZE;
        if (bit_index_count == 0) {
            bit_index_count = 1;
        }
        for (int j = 0; j < bit_index_count; ++j) {
            if (bitmap_test(malloc_gc_bits, j)) {
                bitmap_grow_set(gc_bits, bit_index_end - j, true);
            }
        }
    }

    c->stack_gc_bits = gc_bits;
    c->stack_offset = end;
    free(items);
}
