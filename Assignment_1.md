# Assignment 1:

1. Where are your structs, mappings and arrays stored.

2. How they behave when executed or called.

3. Why don’t you need to specify memory or storage with mappings


## 1. Where are your structs,mappings and arrays stored?
- In Solidity, the storage location depends on how and where they’re declared:

### Storage (on-chain, persistent)

- State variables declared at the contract level are always stored in storage. This applies to structs, mappings, and arrays declared outside of functions. Storage is expensive (gas-wise) but persists between function calls.
```
contract MyContract {
    mapping(address => uint) public balances; // storage
    uint[] public myArray;                    // storage
    MyStruct public myStruct;                 // storage
}
```
### Memory (temporary, in-function)

- Structs and arrays can be declared in memory inside a function. They exist only for the duration of the function call and are cheaper than storage. Mappings cannot be created in memory.
```
function foo() public pure {
    uint[] memory tempArray = new uint[](10); // memory
    MyStruct memory tempStruct;               // memory
}
```
### Calldata (read-only, external input)

- Function parameters in external functions can use calldata. It's the cheapest option since the data isn't copied — it's read directly from the call input. Like memory, it's temporary.
```
function bar(uint[] calldata inputArray) external { ... }
```
### Stack

- Simple local variables (like uint, bool) live on the stack, but structs, mappings, and arrays are too complex and instead use pointers that reference storage or memory.


### 2. How they behave when executed or called:
### Storage

- When you read or write a storage variable, the EVM executes SLOAD and SSTORE opcodes respectively. These are the most expensive operations in the EVM. A storage slot is 32 bytes, and structs/arrays are laid out sequentially across slots. Mappings use a hash of the key + slot position to find their value, so they have no "length" and can't be iterated natively.

### Memory

- Allocated fresh on every function call and wiped when the call ends. The EVM uses MLOAD and MSTORE opcodes, which are much cheaper than storage. Memory is laid out linearly — arrays in memory have a length prefix followed by their elements. Structs are packed sequentially. Memory expands dynamically but gas cost grows quadratically as it gets large.

### Calldata

- Read with CALLDATALOAD / CALLDATACOPY. It's the cheapest because the data is never copied into a new location — you read directly from the transaction input. It's immutable, so you can't modify it. Passing arrays as calldata instead of memory in external functions saves meaningful gas.

### Stack

- The EVM stack holds up to 1024 items, each 32 bytes. Simple values live here directly. Structs and arrays don’t live on the stack themselves — instead a pointer or offset referencing their memory/storage location sits on the stack. If you have too many local variables, you hit the “stack too deep” compiler error.

### How references behave (this is where bugs happen)

- When you assign a storage variable to a local variable, you get a storage pointer — both point to the same data. Modifying the local variable modifies the actual state:
```
MyStruct storage s = myStructs[0]; // pointer, not a copy
s.value = 99; // this writes to storage
```
- But with memory, you get a full copy:
```
MyStruct memory s = myStructs[0]; // copy
s.value = 99; // does NOT affect storage
```
### 3. Why don’t you need to specify memory or storage with mappings?
- Because mappings can only ever exist in storage — the compiler knows this, so there’s nothing to disambiguate.

#### Here’s why mappings are fundamentally incompatible with memory:

- Their structure doesn’t translate to memory

- Mappings work by hashing a key against a storage slot position (keccak256(key . slot)) to find a value anywhere in the 2²⁵⁶ storage space. This is a sparse, unbounded structure. Memory is a tightly packed, linearly addressed space allocated per function call — there's no equivalent mechanism to implement that kind of arbitrary key lookup there.

- They have no known size

- Memory allocation requires knowing how much space to reserve. Arrays have a length, structs have fixed fields — the compiler can calculate their size. A mapping has no defined bounds, no length, and its values are scattered across the storage space. The EVM has no way to allocate a block of memory for something with an unknown footprint.

- You can’t copy them

- Because mappings are unbounded and their keys aren’t tracked, you can’t iterate or copy them. Passing a mapping to memory would require copying it, which is impossible when you don’t know what’s in it. For the same reason, mappings also can’t be passed directly as function arguments or returned from functions.

- So when you declare a mapping, the compiler implicitly treats it as storage because that’s the only valid option. Requiring you to write storage explicitly would be redundant — there's no alternative it needs to distinguish from.


